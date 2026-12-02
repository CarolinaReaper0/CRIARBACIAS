;--------------------------------------------------------
; CRIARBACIAS
; Version: 1.0.0
; Author: @CarolinaReaper0
;
; Comando: CRIARBACIAS
; Detecta áreas fechadas, cria contornos automaticamente, gera hachuras e organiza cada bacia em uma camada própria.
;
; Licença: MIT
; https://github.com/CarolinaReaper0/CRIARBACIAS/
;--------------------------------------------------------
(vl-load-com)

(defun c2p:entities-after (before / e result)
  (setq e (if before (entnext before) (entnext)))
  (while e (setq result (cons e result) e (entnext e)))
  (reverse result))

(defun c2p:type-is (ename types)
  (member (cdr (assoc 0 (entget ename))) types))

(defun c2p:erase-list (items)
  (foreach item items (if (and item (entget item)) (entdel item))))

(defun c2p:selection-list (ss / n result)
  (setq n 0)
  (repeat (sslength ss)
    (setq result (cons (ssname ss n) result) n (1+ n)))
  result)

(defun c2p:safearray-list (value)
  (if (= (type value) 'VARIANT)
    (setq value (vlax-variant-value value)))
  (vlax-safearray->list value))

(defun c2p:selection-bounds (items / obj lo hi lo-list hi-list mn mx)
  (foreach item items
    (setq obj (vlax-ename->vla-object item))
    (vla-GetBoundingBox obj 'lo 'hi)
    (setq lo-list (c2p:safearray-list lo)
          hi-list (c2p:safearray-list hi))
    (if mn
      (setq mn (mapcar 'min mn lo-list) mx (mapcar 'max mx hi-list))
      (setq mn lo-list mx hi-list)))
  (list mn mx))

(defun c2p:hatch-key (ename / obj lo hi lo-list hi-list area)
  (setq obj (vlax-ename->vla-object ename))
  (vla-GetBoundingBox obj 'lo 'hi)
  (setq lo-list (c2p:safearray-list lo)
        hi-list (c2p:safearray-list hi)
        area    (vla-get-Area obj))
  (mapcar '(lambda (x) (rtos x 2 6)) (append (list area) lo-list hi-list)))

(defun c2p:make-probe-hatches (mn mx count / dx dy step nx ny ix iy point
                                before made hatch key keys result attempt)
  (setq dx (abs (- (car mx) (car mn)))
        dy (abs (- (cadr mx) (cadr mn))))
  (if (or (< dx 1e-9) (< dy 1e-9))
    nil
    (progn
      (setq step (/ (max dx dy) (float count))
            nx   (max 1 (fix (/ dx step)))
            ny   (max 1 (fix (/ dy step)))
            ix   0)
      (while (< ix nx)
        (setq iy 0)
        (while (< iy ny)
          (setq point (list (+ (car mn) (* (+ ix 0.5) step))
                            (+ (cadr mn) (* (+ iy 0.5) step))
                            0.0)
                before (entlast)
                attempt (vl-catch-all-apply 'vl-cmdf
                          (list "_.-HATCH" point "")))
          (if (not (vl-catch-all-error-p attempt))
            (foreach hatch (c2p:entities-after before)
              (if (c2p:type-is hatch '("HATCH"))
                (progn
                  (setq key (c2p:hatch-key hatch))
                  (if (member key keys)
                    (entdel hatch)
                    (setq keys (cons key keys) result (cons hatch result)))))))
          (setq iy (1+ iy)))
        (setq ix (1+ ix)))
      (reverse result))))

(defun c2p:setup-boundary-layer (doc layerName / layers layer ltypeTable)
  (setq layers (vla-get-Layers doc))
  (setq ltypeTable (vla-get-Linetypes doc))
  (if (vl-catch-all-error-p (vl-catch-all-apply 'vla-Item (list ltypeTable "CENTER")))
    (vl-catch-all-apply 'vla-Load (list ltypeTable "CENTER" "acad.lin")))

  (if (vl-catch-all-error-p (vl-catch-all-apply 'vla-Item (list layers layerName)))
    (setq layer (vla-Add layers layerName))
    (setq layer (vla-Item layers layerName)))

  (vla-put-Color layer acWhite)
  (vl-catch-all-apply 'vla-put-Linetype (list layer "CENTER"))
  (vl-catch-all-apply 'vla-put-Lineweight (list layer 200))
  layer)

(defun c2p:setup-basin-layer (layerName colorIndex)
  (if (not (tblsearch "LAYER" layerName))
    (command "_.LAYER" "_M" layerName "_C" colorIndex layerName "_TR" "17" layerName ""))
  (command "_.LAYER" "_C" colorIndex layerName "_TR" "17" layerName ""))

(defun c2p:get-basin-name (index / charCode name)
  (setq index (1+ index))
  (setq name "")
  (while (> index 0)
    (setq charCode (+ 65 (rem (1- index) 26)))
    (setq name (strcat (chr charCode) name))
    (setq index (fix (/ (1- index) 26))))
  (strcat "Bacia_" name))

(defun c:CRIARBACIAS (/ *error* doc oldvars src source bounds mn mx probe-count
                       hatches hatch boundary-before created new-boundaries cnt bObj
                       colorList colorIdx basinLayer hatchObj i entData ssFront)
  (setq doc (vla-get-ActiveDocument (vlax-get-acad-object))
        oldvars (mapcar '(lambda (v) (cons v (getvar v)))
                        '(CMDECHO HPNAME HPASSOC HPISLANDDETECTION PEDITACCEPT)))
  
  (defun *error* (msg)
    (foreach pair oldvars (setvar (car pair) (cdr pair)))
    (vla-EndUndoMark doc)
    (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*EXIT*")))
      (prompt (strcat "\nCRIARBACIAS error: " msg)))
    (princ))

  (prompt "\nSelect all geometry that surrounds the areas to keep: ")
  (setq src (ssget '((0 . "LINE,ARC,CIRCLE,ELLIPSE,LWPOLYLINE,POLYLINE,SPLINE"))))
  
  (if (not src)
    (prompt "\nNothing selected; no drawing objects were changed.")
    (progn
      (setq probe-count 40
            source      (c2p:selection-list src)
            bounds      (c2p:selection-bounds source)
            mn          (car bounds)
            mx          (cadr bounds))
      
      (vla-StartUndoMark doc)
      (setvar 'CMDECHO 0)
      (setvar 'HPNAME "SOLID")
      (setvar 'HPASSOC 0)
      (setvar 'HPISLANDDETECTION 0)
      (setvar 'PEDITACCEPT 1)
      
      ;; Setup standard boundary layer safely using ActiveX
      (c2p:setup-boundary-layer doc "Divisão-bacia")

      (prompt "\nProbing for enclosed areas...")
      (setq hatches (c2p:make-probe-hatches mn mx probe-count))
      
      (if hatches
        (progn
          (setq cnt 0
                colorList '(51 31 57 160 130 211 36 181 80)
                i 0)

          (foreach hatch hatches
            (setq boundary-before (entlast))
            
            ;; Generate boundary polyline
            (if (not (vl-catch-all-error-p
                       (vl-catch-all-apply 'vl-cmdf
                         (list "_.HATCHEDIT" hatch "_boundary" "_polyline" "_no"))))
              (setq cnt (1+ cnt))
            )
            
            (setq created (c2p:entities-after boundary-before)
                  new-boundaries
                    (append
                      (vl-remove-if-not
                        '(lambda (e) (c2p:type-is e '("LWPOLYLINE" "POLYLINE" "REGION")))
                        created)
                      new-boundaries))

            ;; Determine unique layer name and loop through color sequence list
            (setq basinLayer (c2p:get-basin-name i))
            (setq colorIdx (nth (rem i (length colorList)) colorList))

            ;; Create basin layer with color and 17% transparency via command fallback
            (c2p:setup-basin-layer basinLayer colorIdx)

            ;; Move the individual hatch to its respective Bacia layer and set color to ByLayer
            (setq hatchObj (vlax-ename->vla-object hatch))
            (vl-catch-all-apply 'vla-put-Layer (list hatchObj basinLayer))
            
            ;; Force hatch color to ByLayer via DXF modification
            (setq entData (entget hatch))
            (if (assoc 62 entData)
              (setq entData (subst '(62 . 256) (assoc 62 entData) entData))
              (setq entData (append entData '((62 . 256))))
            )
            (entmod entData)

            (setq i (1+ i)))

          ;; Explicitly move all newly generated boundaries back to 'Divisão-bacia' layer
          (foreach b new-boundaries
            (setq bObj (vlax-ename->vla-object b))
            (vl-catch-all-apply 'vla-put-Layer (list bObj "Divisão-bacia"))
          )

          ;; Erase original fragmented linework
          (c2p:erase-list source)

          ;; Bring all created boundary polylines to front and leave them selected
          (if new-boundaries
            (progn
              (setq ssFront (ssadd))
              (foreach b new-boundaries (ssadd b ssFront))
              (vl-cmdf "_.DRAWOVER" ssFront "_Front") ; fallback standard draworder command
              (sssetfirst nil ssFront)
            )
          )

          (prompt
            (strcat
              "\nSuccessfully cleaned up fragment lines. Created "
              (itoa (length new-boundaries))
              " boundary polylines on 'Divisão-bacia' (brought to front and selected), and assigned "
              (itoa (length hatches))
              " hatches to individual basin layers with ByLayer color and 17% transparency.")))
        (prompt
          "\nNo enclosed areas were detected; source geometry was retained."))

      (foreach pair oldvars (setvar (car pair) (cdr pair)))
      (vla-EndUndoMark doc)))
  (princ))

(prompt "\nCRIARBACIAS workflow loaded. Run with CRIARBACIAS command.")
(princ)

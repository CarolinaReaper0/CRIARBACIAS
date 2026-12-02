# CRIARBACIAS

Rotina AutoLISP para AutoCAD e Civil 3D que detecta áreas fechadas, cria contornos automaticamente, gera hachuras e organiza cada bacia em uma camada própria.

## Visão Geral

O comando `CRIARBACIAS` foi desenvolvido para agilizar processos de delimitação de bacias hidrográficas, sub-bacias de contribuição, áreas de drenagem e outras regiões definidas por geometrias fechadas.

A rotina analisa linhas, arcos, splines e demais entidades selecionadas, identifica áreas fechadas, cria polilinhas de contorno e gera hachuras organizadas em layers individuais.

Ao final do processo, os contornos são movidos para uma layer padronizada chamada `Divisão-bacia`, posicionados à frente dos demais objetos e mantidos selecionados para edição.

## Funcionalidades

- Detecta automaticamente áreas fechadas.
- Cria polilinhas de contorno para cada área encontrada.
- Gera hachuras sólidas para representação visual das bacias.
- Cria automaticamente uma layer para cada bacia.
- Aplica cores automaticamente às bacias.
- Configura transparência de 17% nas hachuras.
- Define as hachuras com cor ByLayer.
- Move todos os contornos para a layer `Divisão-bacia`.
- Posiciona os contornos à frente dos demais objetos.
- Remove a geometria fragmentada original.
- Executa todas as operações em um único passo.

## Objetos Suportados

- LINE
- ARC
- CIRCLE
- ELLIPSE
- LWPOLYLINE
- POLYLINE
- SPLINE

## Instalação

### Método 1 - APPLOAD

1. Baixe o arquivo `CRIARBACIAS.lsp`.
2. No AutoCAD ou Civil 3D execute:

```text
APPLOAD
```

3. Selecione o arquivo `CRIARBACIAS.lsp`.
4. Clique em **Load**.

### Método 2 - Startup Suite

Para carregar automaticamente a rotina em cada inicialização:

1. Execute:

```text
APPLOAD
```

2. Clique em **Contents...** na seção **Startup Suite**.
3. Adicione o arquivo `CRIARBACIAS.lsp`.

## Utilização

Execute:

```text
CRIARBACIAS
```

Selecione todas as entidades que delimitam as áreas desejadas.

A rotina irá:

1. Detectar todas as regiões fechadas.
2. Criar hachuras temporárias para identificar cada região.
3. Gerar polilinhas de contorno.
4. Criar layers individuais para cada bacia.
5. Organizar as hachuras em suas respectivas layers.
6. Mover os contornos para a layer `Divisão-bacia`.
7. Apagar a geometria original utilizada na geração.

## Estrutura Gerada

Exemplo:

```text
Divisão-bacia
├── Limite da Bacia A
├── Limite da Bacia B
└── Limite da Bacia C

Bacia_A
├── Hatch

Bacia_B
├── Hatch

Bacia_C
├── Hatch
```

## Convenção das Layers

As bacias são nomeadas automaticamente:

```text
Bacia_A
Bacia_B
Bacia_C
...
Bacia_Z
Bacia_AA
Bacia_AB
...
```

Todos os contornos são armazenados na layer:

```text
Divisão-bacia
```

## Aplicações

- Delimitação de bacias hidrográficas.
- Estudos hidrológicos.
- Projetos de drenagem urbana.
- Áreas de contribuição.
- Planejamento de microdrenagem.
- Compartimentação de áreas para modelagem hidráulica.
- Organização gráfica de bacias em projetos Civil 3D.

## Observações

As áreas precisam estar completamente fechadas para que a rotina consiga identificá-las.

Pequenas interrupções entre entidades podem impedir a geração da bacia correspondente.

## Atenção

A rotina remove automaticamente as entidades utilizadas como base para a criação das bacias.

Caso deseje preservar as geometrias originais, remova ou comente a seguinte linha do código:

```lisp
(c2p:erase-list source)
```

## Exemplo

### Antes

- Linhas fragmentadas
- Arcos
- Splines
- Contornos desconectados

### Depois

- Polilinhas fechadas
- Hachuras organizadas por layer
- Transparência aplicada
- Contornos destacados em primeiro plano

## Licença

Este projeto está licenciado sob a licença MIT. Consulte o arquivo `LICENSE` para mais informações.

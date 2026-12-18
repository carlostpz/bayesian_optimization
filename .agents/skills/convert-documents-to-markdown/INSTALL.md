# Instalação — convert-documents-to-markdown

> Arquivo local deste repositório; **não** faz parte do upstream
> (`firecrawl/anydoc`). O `SKILL.md` é cópia fiel do upstream — não editar.

A skill é só instruções: não há binário próprio nem dependência Python obrigatória.
O conversor é o **anydoc**, disponível como CLI (npm), biblioteca Python ou crate Rust.
Escolha **uma** via; o resultado é o mesmo Markdown.

## Requisito mínimo (via npx, sem instalação)

- Node.js **20 ou superior** com `npx`.
- Acesso à rede na primeira execução: o `npx` baixa o binário pré-compilado da
  plataforma e o guarda no cache do npm.

```bash
npx -y @firecrawl/anydoc --help
```

Se este comando imprimir o uso da CLI, nada mais precisa ser instalado.

## Vias alternativas

### CLI permanente (recomendado em cluster ou uso repetido)

```bash
npm install -g @firecrawl/anydoc
anydoc --help
```

Sem `sudo` e sem escrita em diretório de sistema: se `npm prefix -g` apontar para um
caminho sem permissão, configure `npm config set prefix ~/.local` e garanta
`~/.local/bin` no `PATH`.

### Python

```bash
pip install firecrawl-anydoc          # ou: uv pip install firecrawl-anydoc
python -c "import anydoc; print(anydoc.to_markdown('arquivo.docx'))"
```

Em ambiente gerenciado (PEP 668), usar venv ou `pipx`; não instalar no Python do sistema.

### Rust

```bash
cargo add anydoc
```

## OCR (PDF digitalizado)

O anydoc não faz OCR: PDF de páginas escaneadas sai com código 3. Para enviar essas
páginas ao Firecrawl Parse:

```bash
anydoc scan.pdf --ocr hosted                 # sem cadastro, limite baixo
anydoc scan.pdf --ocr hosted --api-key "$FIRECRAWL_API_KEY"
```

Somente o documento que precisa de OCR sai da máquina. Sem rede, a alternativa é
o `ocrmypdf` (cria camada de texto) e então reconverter — ele exige o `tesseract`
e o pacote de idioma instalados (`-l por` só funciona com `tesseract-ocr-por`):

```bash
ocrmypdf -l por scan.pdf scan-ocr.pdf && anydoc scan-ocr.pdf
```

## Fallback sem Node

Quando não há Node disponível, os conversores abaixo cobrem parte dos formatos com
qualidade inferior (tabela do README do anydoc): `pandoc` (~5 de 14 formatos) e
`libreoffice` (~12 de 14, via `--convert-to`). Não substituem o anydoc para `.xls`,
`.xlsb` ou `.odp`; servem para desbloquear a leitura.

```bash
pandoc -t gfm arquivo.docx -o arquivo.md
soffice --headless --convert-to "txt:Text (encoded):UTF8" arquivo.pptx
```

## Verificação

```bash
npx -y @firecrawl/anydoc --help          # via npx
anydoc --help                            # via global
python -c "import anydoc"                # via PyPI
```

Converter um arquivo real de teste e conferir que a saída começa com Markdown
(cabeçalho `#`) fecha a verificação.

## Problemas comuns

| Sintoma | Causa provável | Correção |
|---|---|---|
| `npx` falha com `EACCES` | prefixo global sem permissão | `npm config set prefix ~/.local` |
| código de saída 3 | PDF com páginas escaneadas | `--ocr hosted` ou `ocrmypdf` |
| `anydoc: unsupported format` | extensão ausente ou errada | `--format <nome>` explícito |
| código 2 | erro de uso da CLI | conferir argumentos com `--help` |

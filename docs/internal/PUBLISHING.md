# Publicação no Cinnamon Spices

Conta do autor: `mykesarria`. UUID público: `cinnametrics@mykesarria`.
Versão atual: `0.9.1`. A publicação depende da revisão e aceitação pela equipe do Cinnamon.

## Pacote para enviar

```sh
npm run check
python3 scripts/package.py
```

Use `dist/cinnametrics-spices-v0.9.1.zip` para preparar o Pull Request.
Ele contém a pasta `cinnametrics@mykesarria/`, com `info.json`, `screenshot.png`,
README, fontes e `files/cinnametrics@mykesarria/`. As traduções compiladas `.mo`
são excluídas dessa variante. Os outros ZIPs são para instalação manual e fontes.

`info.json` identifica o autor como `mykesarria`. O ícone quadrado está em
`files/cinnametrics@mykesarria/icon.png`; sua fonte é `artwork/icon.svg`.

O empacotador deixa fora do ZIP de Spices os `.mo`, a pasta `tools/` (uso de
desenvolvimento) e a pasta `docs/internal/` inteira. Em `docs/` ficam só os documentos públicos.

## Capturas

- `screenshot.png`: montagem de 1600x960 com telas desenhadas pelo applet a partir de dados de exemplo (pulso, organizador, alertas no tema claro e placa de vídeo no escuro).
- `screenshots/pulse.gif`: placa de vídeo e pulso com dados de exemplo; a duração de cada etapa foi ajustada.
- `screenshots/organizer-en.png`: organizador em inglês, com a mesma placa de exemplo.

Os dados de exemplo só substituem as leituras; interface, cores e pulso são do applet. A placa mostrada
(Radeon RX 9060 XT) não foi testada. Manter o aviso na imagem e no README.

Refeitas em 2026-12-29 no Cinnamon 6.6.9 isolado (Xephyr), tema Mint-Y.

## Envio pela conta mykesarria

O título e a descrição em inglês estão em [SPICES-PR.md](SPICES-PR.md).

Enviado em 2026-12-29: [linuxmint/cinnamon-spices-applets#9597](https://github.com/linuxmint/cinnamon-spices-applets/pull/9597),
branch `add-cinnametrics` do fork `mykesarria/cinnamon-spices-applets`.

### Pendências antes do envio

- [x] Suspender e retomar: Mint 27 (X11 e Wayland) e Mint 22.3 em 2026-12-22. Dell (notebook, na tomada) em 2026-12-29: 74 s suspenso, leituras de volta e nenhum erro.
- [x] Reiniciar a sessão e confirmar que as escolhas permanecem salvas (Mint 27 e Mint 22.3, 2026-12-22; Dell, build final, 2026-12-29).
- [x] Ler as instruções de revisão do Spices e revisar o código com base nelas: o README do repositório recomenda fortemente (não obriga) para código feito com IA.
- [x] Rodar `./validate-spice cinnametrics@mykesarria` no clone atualizado (2026-12-29, sem erros).
- [x] Verificador de padrões do envio (`linuxmint/github-actions`, pattern-checker): 0 avisos em 2026-12-28, com o programa oficial (90 regras, versão de 2026-12-27). O resultado oficial aparece como comentário no PR.

### Submissão

1. Faça um fork de [linuxmint/cinnamon-spices-applets](https://github.com/linuxmint/cinnamon-spices-applets)
   para a conta `mykesarria`.
2. Clone seu fork e crie uma branch para o CinnaMetrics.
3. Extraia o ZIP de Spices na raiz do clone. Somente a pasta do CinnaMetrics deve ser adicionada.
4. Na raiz do clone, execute `./validate-spice cinnametrics@mykesarria`.
   O validador usa Python, Pillow e as ferramentas Gettext `msgfmt` e `xgettext`.
5. Faça commit e push da branch. Use um título como
   `cinnametrics@mykesarria: add CinnaMetrics system monitor`.
6. Abra um Pull Request da sua branch para `linuxmint/cinnamon-spices-applets:master`.
   Descreva o applet, as dependências opcionais, as versões de Cinnamon testadas
   e as verificações executadas.
7. Responda aos comentários da revisão. Após o merge, a infraestrutura atualiza
   a página e a disponibilidade em Configurações do Sistema → Applets → Baixar.

As atualizações futuras seguem o mesmo processo de Pull Request. Um ZIP publicado
apenas como GitHub Release não adiciona o applet ao catálogo do Cinnamon Spices.

## Migração das configurações de desenvolvimento

O Cinnamon considera `cinnametrics@local` e `cinnametrics@mykesarria` applets distintos.
Use **Exportar para um arquivo** no menu das configurações da instância antiga e
**Importar de um arquivo** na instância nova. Confira a ordem, os formatos e os
alertas antes de remover a instância antiga. Nenhum arquivo de preferências é
reescrito pelo applet para realizar essa migração.

## Referências oficiais

- [Estrutura e fluxo de publicação](https://github.com/linuxmint/cinnamon-spices-applets#file-structure)
- [Validador oficial](https://github.com/linuxmint/cinnamon-spices-applets/blob/master/validate-spice)
- [Regras para Pull Requests](https://github.com/linuxmint/cinnamon-spices-applets/blob/master/.github/CONTRIBUTING.md)
- [Critérios de revisão](https://github.com/linuxmint/cinnamon-spices-applets/blob/master/.github/copilot-instructions.md)

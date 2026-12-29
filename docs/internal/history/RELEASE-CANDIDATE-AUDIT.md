# Auditoria da candidata 0.8.14 — 2026-09-23

> Registro histórico anterior à preparação para Spices. O UUID público agora é `cinnametrics@mykesarria`; veja [PUBLISHING.md](../PUBLISHING.md).

## Resultado

A candidata passou nas verificações automatizadas executáveis neste ambiente, após as correções abaixo. A publicação está **pendente de validação visual em Cinnamon ativo e de testes em hardware diversificado**. Fixtures e uma coleta no contêiner não comprovam exatidão universal dos sensores.

## Verificações executadas

- `npm run check` com TypeScript 5.8.3: traduções, tipos, 275 testes TypeScript/JavaScript, 40 testes Python, build e sintaxe do JavaScript passaram.
- `node tests/live.cjs`: coleta básica Linux passou no contêiner (CPU, memória, armazenamento e hwmon); não havia interface de rede visível nesse ambiente.
- `python3 -m py_compile`, `bash -n` e validação JSON: passaram.
- `scripts/package.py`: ZIP do applet íntegro; duas gerações consecutivas produziram hashes idênticos para ambos os ZIPs.
- APIs usadas pelo applet foram comparadas com o código Cinnamon 6.6.9 instalado (`setAllowedLayout`, orientação, tamanho de ícones e Settings). Isso é uma checagem estática, não uma execução da interface.

## Falhas encontradas e corrigidas

1. **Precisão individual parcialmente ignorada.** A escolha de zero casas em frequência GHz, potência, tensão, corrente e latência não era respeitada. Bytes e taxas no formato automático ignoravam overrides. `Formatter.ts` agora conserva o formato adaptativo em “Herdar global” e aplica 0–3 casas quando a escolha é explícita. Há regressão cobrindo os dois caminhos.
2. **Números sem identificação no painel.** Desativar o ícone de uma métrica sob o estilo padrão “ícones” podia deixar apenas `50%`, sem indicar CPU/RAM. O painel agora mostra o rótulo quando não há ícone; “Ocultar rótulo” continua sendo respeitado. Há regressão para ambos os casos.
3. **Leituras inválidas de bateria pareciam válidas.** `capacity=999` virava 100% e energia negativa podia aparecer como dado normal. Valores diretos fora do [contrato da classe power supply do kernel](https://docs.kernel.org/power/power_supply_class.html) são descartados; capacidade pode ser derivada de energia/carga válidas. O cache de capacidades é limpo quando o pack deixa de estar presente. Há regressão para leitura inválida, recuperação e substituição do pack.
4. **Falha de sensor de temperatura parecia ausência comum.** O formatador transformava `fault`, `disabled` e `invalid` em `-- °C`. Esses estados agora preservam a mensagem específica; apenas a leitura indisponível comum usa `-- °C`.

## Pendências antes da publicação estável

### Interface e acessibilidade

- Executar em Cinnamon real: painéis superior/inferior/esquerdo/direito, escala normal e HiDPI, tema claro/escuro, popup aberto durante atualização e hotplug, editor GTK com janela estreita, tooltip, suspensão/retomada e remoção do applet durante I/O.
- Revisar as cores fixas em `stylesheet.css` com os temas reais. Em fundos de referência branco e cinza escuro `#2b2b2b`, as razões calculadas para o amarelo `#d9a400` são 2,27:1 e 6,24:1; para o laranja `#e67e22`, 2,85:1 e 4,97:1; para o vermelho crítico `#e53935`, 4,23:1 e 3,35:1. Várias combinações ficam abaixo da [referência de 4,5:1 para texto normal da WCAG 2.2](https://www.w3.org/TR/wcag/#contrast-minimum). O fundo efetivo depende do tema Cinnamon. Estados de alerta também merecem indicação textual acessível, além da cor.
- Conferir a largura do popup e do organizador com traduções longas e 64 métricas. Os testes atuais provam comportamento de atores e limites declarados, não pixels renderizados.

### Precisão e compatibilidade de hardware

- Comparar CPU, memória, rede e disco com contadores do mesmo intervalo no próprio sistema. Para métricas derivadas, conferir fórmulas e unidade, sem esperar identidade com ferramentas que usam janelas ou definições diferentes.
- Testar pelo menos: Intel i915/Xe, AMD APU/dGPU, NVIDIA com e sem `nvidia-smi`; notebook com bateria `energy_*` e outro `charge_*`; NVMe/SATA, Btrfs e LVM/device-mapper; Ethernet, Wi-Fi e VPN; sensores hwmon com ausência, alarmes e `fault`.
- Registrar por dispositivo o dado bruto, a fonte escolhida, o valor exibido e uma ferramenta de comparação. Especialmente Intel RC6, qualidade Wi-Fi, potência por delta e tempo de bateria são estimativas/medidas derivadas e não devem ser descritas como precisão perfeita universal.
- Fazer soak com ciclos de suspensão, hotplug e abertura contínua do popup, verificando erros JS/Cjs/GLib e crescimento de atores/processos. A coleta de contêiner desta auditoria não cobre isso.

### Identidade da distribuição

- O artefato produzido ainda tem UUID `cinnametrics@local` e versão `0.8.14`. Definir o UUID e a convenção de versão da publicação antes de distribuir a release candidate. Uma troca de UUID deve incluir migração explícita de configurações e domínio de tradução; não deve ser feita por uma simples renomeação do ZIP.

## Critério de saída sugerido

Aprovar a release candidate pública após pelo menos uma sessão Cinnamon real sem erro atribuível ao applet, uma rodada visual nos quatro lados do painel em tema claro/escuro, e uma matriz de hardware com fontes e divergências documentadas. A versão está apta a esses ensaios; os testes automatizados isoladamente ainda não justificam chamar a coleta de perfeita em hardwares diferentes.

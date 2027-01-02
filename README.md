# MegaCheck 🍀

Aplicativo Android (Flutter / Material 3) completo para acompanhar **Mega-Sena** e **Lotofácil** em um só lugar — com histórico oficial offline embutido, atualização automática, conferência retroativa e futura dos seus jogos, detector de combinações já sorteadas, controle de **Bolões**, notificações em segundo plano e estatísticas avançadas.

## 📱 Telas

### Início

Último sorteio, prêmio do próximo concurso, atalhos e o resumo de acertos dos seus jogos.

<p align="center"><img src="docs/prints/inicio.jpg" width="320" alt="Tela Início"></p>

### Jogos

Seus jogos salvos, com o histórico de acertos e o aviso do último concurso.

<p align="center"><img src="docs/prints/jogos.jpg" width="320" alt="Tela Jogos"></p>

### Sorteios

Todos os concursos, com busca e filtros de acumulados ou com ganhador.

<p align="center"><img src="docs/prints/sorteios.jpg" width="320" alt="Tela Sorteios"></p>

### Estatísticas

Gráfico de prêmios e ranking das dezenas mais sorteadas.

<p align="center"><img src="docs/prints/estatisticas.jpg" width="320" alt="Tela Estatísticas"></p>

## 📥 Baixar e instalar (Android)

Baixe o APK mais recente diretamente na aba **[Releases](https://github.com/jbcanto-wq/megacheck/releases/latest)**:

1. No celular Android, baixe o arquivo `MegaCheck-v2.2.1.apk`.
2. Abra o arquivo baixado e, se o sistema pedir, autorize **"Instalar apps desconhecidos"** para o navegador ou gerenciador de arquivos.
3. Como o APK é distribuído fora da Play Store (assinatura local), o Google Play Protect pode exibir um aviso padrão — basta tocar em **Instalar mesmo assim**.
4. **Vindo da `2.1.0` ou anterior:** a assinatura do app mudou na `2.2.0`. Antes, exporte o backup em **Ajustes**, desinstale, instale a nova versão e importe o backup.

> **Compatibilidade:** Android 7.0 (API 24) ou superior.

---

## ✨ Principais recursos

### 1. Mega-Sena e Lotofácil no mesmo app
- Alternância rápida no topo da tela entre **Mega-Sena** (6 a 20 de 60) e **Lotofácil** (15 a 20 de 25).
- **Histórico completo offline já embutido** no APK:
  - **Mega-Sena:** 3.099 concursos (do nº 1 em 11/03/1996 até o nº 3099 em 15/12/2026)
  - **Lotofácil:** 3.861 concursos (do nº 1 em 29/09/2003 até o nº 3861 em 22/12/2026)
- **Atualização automática** ao abrir o app (ou puxando para baixo / botão de sincronizar), usando duas fontes públicas com fallback automático.

### 2. Seus jogos, checagem futura e histórico
- Volante interativo com dicas opcionais de **frequência** ou **atraso** em cada dezena.
- **Detector em tempo real:** avisa na hora se a combinação (ou parte de um jogo múltiplo) já ganhou o prêmio máximo em algum concurso anterior.
- **Conferência retroativa:** mostra quantas vezes seu jogo teria acertado cada faixa (**Sena/Quina/Quadra/Terno** na Mega-Sena; **15/14/13/12/11** na Lotofácil).
- **Acompanhamento de sorteios futuros:** monitora automaticamente todos os novos concursos lançados após o cadastro.
- **Raio-X e "Trocar dezena":** analisa cada número e sugere alternativas (menos sorteadas, mais atrasadas ou mais sorteadas), mostrando na hora se a nova combinação fica inédita.
- **Colagem rápida em lote:** cole vários jogos de uma mensagem do WhatsApp ou bloco de notas e salve todos com um toque.

### 3. Controle de Bolões
- Cadastre vários jogos no mesmo bolão, concurso alvo e tarifa extra opcional.
- Controle **participantes, quantidade de cotas e status Pago / Pendente**.
- Cálculo automático do valor por cota, total arrecadado e **divisão proporcional de prêmios**.
- Compartilhamento da prestação de contas formatada para WhatsApp.

### 4. Alertas Prioritários de Prêmio e Notificações
- Canal exclusivo de **prioridade alta** com som, vibração especial e cor dourada toda vez que algum **jogo salvo ou Bolão** ganhar prêmio (Quadra/Quina/Sena na Mega-Sena; 11 a 15 acertos na Lotofácil).
- **Cálculo exato de apostas múltiplas** (ex.: 7 dezenas acertando 5 = 2 Quinas + 5 Quadras) e valor por cota para Bolões.
- Banner dourado comemorativo dentro do app quando o último concurso tiver prêmio.
- Opções em **Ajustes**: *"Avisar somente quando ganhar prêmio"*, *"Incluir Bolões nas notificações"* e botão **"Simular notificação de prêmio"**.
- Serviço nativo Android (`JobScheduler`) que verifica em segundo plano mesmo com o app fechado (inclusive após reiniciar o celular).

### 5. Estatísticas, Gráficos e Gerador de Jogos Inéditos
- **Filtros por período/década:** *Tudo*, *Últ. 30*, *Últ. 100*, *Últ. 500*, *2020+*, *2010–19*, *2000–09* e *1996–99*.
- Rankings de **mais sorteadas**, **menos sorteadas**, **mais atrasadas** e **mapa de calor**.
- **Gráficos:** evolução recente de prêmios, distribuição por faixa/linha do volante e curva da soma das dezenas.
- **Duplas e trincas** que mais saíram juntas.
- **Gerador inteligente de jogos inéditos** com estratégias (*Aleatório Inédito*, *Equilibrado*, *Menos Sorteadas*, *Mais Atrasadas*, *Mais Sorteadas*) e opção de **dezenas fixas**.
- **Tabela de chances e preços** (valores das apostas simples editáveis em Ajustes — padrão atual: R$ 6,00 Mega-Sena e R$ 3,50 Lotofácil).

### 6. Ajustes, Tema Escuro e Backup
- Tema **Claro**, **Escuro** ou **Sistema**.
- **Exportar e importar backup** completo (jogos + bolões) em JSON, por texto ou arquivo.

---

## 🛠️ Como compilar o projeto

Pré-requisitos: **Flutter 3.x** (testado com Flutter 3.50 / Dart 3.14) e **Android SDK**.

```bash
git clone https://github.com/jbcanto-wq/megacheck.git
cd megacheck
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

O APK será gerado em `build/app/outputs/flutter-apk/app-release.apk`.

---

### Assinatura das releases

O GitHub Actions precisa de dois *secrets* (Settings → Secrets and variables → Actions): `KEYSTORE_BASE64` (arquivo `.jks` em base64, alias `megacheck`) e `KEYSTORE_PASSWORD`. Guarde uma cópia da chave: sem ela não dá para atualizar o app por cima.

---

## ⚠️ Aviso importante

- Este aplicativo é um projeto **independente e de código aberto**, sem qualquer vínculo oficial com a Caixa Econômica Federal.
- Os resultados são obtidos de fontes públicas de loterias. Sempre confira bilhetes premiados nos canais oficiais da Caixa.
- **Nota matemática:** na loteria, cada sorteio é independente. Toda aposta simples tem exatamente a mesma probabilidade de sair (**1 em 50.063.860** na Mega-Sena e **1 em 3.268.760** na Lotofácil), mesmo que a combinação seja inédita ou contenha dezenas atrasadas. **Jogue com responsabilidade.**

## Meus outros apps

- [Fórmula 1 em Português](https://github.com/jbcanto-wq/formula-1-em-portugues): acompanhe a F1
- [Controle de Entregas](https://github.com/jbcanto-wq/Entregas-): acompanhe suas compras

## 📄 Licença

Distribuído sob a licença [MIT](LICENSE).

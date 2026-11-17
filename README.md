# GLOBAL LEAGUE SIMULATOR

Simulador de placares de futebol em ambiente web, desenvolvido como Trabalho de
Graduação do curso de Análise e Desenvolvimento de Sistemas.

**Tecnologias:** JavaScript puro (front-end), PHP puro (back-end) e MySQL/MariaDB (banco de dados).
Não usa nenhum framework, nem Composer, nem npm — é só baixar e rodar.

---

## 1. O que instalar

Você precisa de **PHP**, **MySQL** e um **servidor web**. A forma mais fácil de ter os três
de uma vez é instalar o **XAMPP**, que já vem com tudo pronto.

1. Acesse <https://www.apachefriends.org> e baixe o XAMPP para o seu sistema (Windows, macOS ou Linux).
2. Instale normalmente, avançando nas telas (pode aceitar todas as opções padrão).
3. Abra o programa **XAMPP Control Panel**.
4. Clique em **Start** nos módulos **Apache** e **MySQL**. Os dois precisam ficar verdes.

> Se aparecer erro dizendo que a porta 80 está em uso, geralmente é o Skype ou o IIS.
> Feche esse programa e clique em Start de novo.

---

## 2. Colocar o projeto no lugar certo

Copie a pasta inteira `global-league-simulator` para dentro da pasta `htdocs` do XAMPP:

| Sistema | Caminho da pasta `htdocs` |
|---|---|
| Windows | `C:\xampp\htdocs\` |
| macOS | `/Applications/XAMPP/htdocs/` |
| Linux | `/opt/lampp/htdocs/` |

No final você deve ter algo assim:

```
C:\xampp\htdocs\global-league-simulator\index.php
```

---

## 3. Importar o banco de dados

1. Com o **MySQL** ligado no XAMPP, abra o navegador em <http://localhost/phpmyadmin>.
2. Clique na aba **Importar** (no menu de cima).
3. Clique em **Escolher arquivo** e selecione o arquivo `database.sql` que está na pasta do projeto.
4. Role a página até o final e clique em **Executar** (ou *Go*).
5. Deve aparecer uma mensagem verde de sucesso e, na coluna da esquerda, o banco
   **global_league_simulator** com 14 tabelas.

> **Atenção:** o `database.sql` apaga e recria o banco toda vez que é importado.
> Se você já estiver jogando e importar de novo, perde os usuários e as cartas.

### Alternativa pelo terminal

Se preferir a linha de comando, no lugar dos passos acima rode:

```bash
mysql -u root -p < database.sql
```

(No XAMPP padrão a senha é vazia, então é só apertar Enter quando pedir.)

---

## 4. Configurar a conexão com o banco

Abra o arquivo:

```
global-league-simulator/php/includes/config.php
```

**Se você usa o XAMPP com as configurações padrão, não precisa mudar nada.** Ele já vem assim:

```php
define('DB_HOST', '127.0.0.1');                 // servidor do MySQL
define('DB_PORT', 3306);                        // porta padrão do MySQL
define('DB_NOME', 'global_league_simulator');   // nome do banco
define('DB_USUARIO', 'root');                   // usuário do MySQL
define('DB_SENHA', '');                         // senha (vazia no XAMPP padrão)
```

Só mexa aqui se você tiver colocado uma senha no MySQL. Nesse caso, escreva a senha
entre as aspas de `DB_SENHA`.

---

## 5. Rodar e acessar

Com Apache e MySQL ligados no XAMPP, abra o navegador em:

```
http://localhost/global-league-simulator/
```

A tela de login deve aparecer. Clique em **Cadastre-se**, crie sua conta e pronto.
Todo usuário novo começa com **100 moedas virtuais**.

### Alternativa sem XAMPP (servidor embutido do PHP)

Se você já tem PHP e MySQL instalados separadamente, pode rodar sem o Apache.
Abra o terminal dentro da pasta do projeto e digite:

```bash
php -S localhost:8000
```

Depois acesse <http://localhost:8000>. (O MySQL precisa estar rodando do mesmo jeito.)

---

## 6. Como jogar

O sistema tem dois modos:

### Modo Mundo
Você escolhe um dos 196 times reais cadastrados — clubes do Brasileirão, Premier League,
LaLiga, Serie A, Ligue 1 e Bundesliga, os outros clubes da Libertadores 2026 (em "Outros
clubes"), as 48 seleções da Copa de 2026 e os Times Especiais (Brasil 2002, Brasil 1970,
Barcelona 2012, Manchester United 2008, Milan 1989 e França 1998), com um filtro por liga —,
escolhe o adversário, ajusta o esquema tático e o estilo de jogo, e simula um **amistoso**.
Amistosos **não dão moedas**.

### Modo Meu Time
1. Você cria a identidade do seu clube (nome, escudo e cor).
2. Compra pacotes de cartas na **Loja** usando moedas virtuais.
3. Em **Gerenciar Time**, clica em cada posição do campo e escolhe um jogador da sua coleção
   (ou usa o botão *Escalar automaticamente*).
4. Em **Jogar**, o sistema sorteia um adversário do seu nível de força e simula a partida.
   Aqui você **ganha moedas**: 30 pela vitória, 15 pelo empate e 5 pela derrota.
5. Em **Campeonato**, seu clube enfrenta mais 7 clubes, todos contra todos; os três primeiros
   ganham prêmio em moedas (100, 50 e 25).

Na **Coleção** você pode vender cartas (a coleção nunca fica com menos de 16 jogadores
diferentes). Quem é expulso numa partida do Meu Time fica suspenso na seguinte.
Se estiver sem moedas, jogue no Modo Meu Time para ganhar mais.

### Cartas, raridades e pacotes
Cada jogador tem um **over** (força geral) e uma raridade, que sai do over:
Comum (até 72), Raro (73–77), Épico (78–84), Lendário (85–95) e **Prime** (96 ou mais).
A **Loja** tem pacotes de 3 cartas: um por liga, Libertadores (os 32 clubes da fase de grupos de 2026), Champions League, Copa do Mundo
(seleções da Copa de 2026) e Prime (Times Especiais). Antes de comprar, a loja mostra os
jogadores do pacote e a chance de cada faixa de over.

---

## 7. Estrutura das pastas

```
global-league-simulator/
├── css/
│   ├── estilo.css              folha de estilo única (tema escuro)
│   └── fontes.css              fontes do site (arquivos locais, funcionam sem internet)
├── fontes/                     arquivos das fontes (IBM Plex Sans e Orbitron)
├── js/
│   ├── geral.js                funções usadas em todas as telas
│   ├── escolha_time.js         filtro por liga e cartão do time escolhido
│   ├── colecao.js              filtro da coleção por posição
│   ├── abrir_pacote.js         animação de abertura de pacote
│   └── gerenciar_time.js       campo interativo e painel lateral
├── php/
│   ├── includes/
│   │   ├── config.php          ← dados de conexão do banco (editar aqui)
│   │   ├── conexao.php         conexão PDO com o MySQL
│   │   ├── funcoes.php         mensagens do sistema, táticas, funções gerais
│   │   ├── protege.php         bloqueia páginas para quem não está logado
│   │   ├── campo.php           desenho do campo de futebol
│   │   ├── campeonato.php      regras do campeonato do Meu Time
│   │   ├── seletor_times.php   escolha de time do Modo Mundo (filtro por liga)
│   │   ├── cabecalho.php       topo padrão das telas
│   │   └── rodape.php          rodapé padrão das telas
│   └── simulacao/
│       ├── motor.php           motor de simulação (Poisson) e gravação da partida
│       └── preparar_partida.php monta os dois times antes de simular
├── img/                        ícones, imagens das ligas e dos pacotes e avatar
│   └── escudos/                escudos de todos os times (WebP, guardados no navegador por 30 dias)
├── database.sql                script que cria e popula o banco
├── index.php                   tela de login
└── README.md                   este arquivo
```

### Telas do sistema

| Arquivo | Tela |
|---|---|
| `cadastro.php` | Cadastro de usuário |
| `index.php` | Login |
| `menu.php` | Menu principal |
| `modo.php` | Escolha do modo de jogo |
| `mundo_time.php` | [Mundo] Escolha do time |
| `mundo_adversario.php` | [Mundo] Escolha do adversário (amistoso) |
| `escalacao.php` | Escalação e tática |
| `formacoes.php` | Comparação das formações |
| `partida.php` | Resultado da partida |
| `colecao.php` | Coleção de jogadores |
| `loja.php` / `abrir_pacote.php` | Loja e abertura de pacote |
| `criar_time.php` | [Meu Time] Criação do clube |
| `meu_time.php` | [Meu Time] Painel do clube |
| `gerenciar_time.php` | [Meu Time] Gerenciamento do elenco |
| `jogar_partida.php` | [Meu Time] Sorteio do adversário |
| `campeonato.php` | [Meu Time] Campeonato |
| `historico.php` | Histórico de partidas |
| `perfil.php` | Gerenciar usuário |

---

## 8. Como funciona o motor de simulação

O cálculo está em `php/simulacao/motor.php`, todo comentado. Em resumo:

1. **Força por setor** — os 11 titulares são divididos em defesa (GOL, LD, LE, ZAG),
   meio (VOL, MC, MAT, ME, MD) e ataque (PD, PE, ATA). O goleiro pesa 1,5 na média da
   defesa. Quem joga fora da sua posição (natural ou secundária) perde pontos de over.

2. **Ajuste tático** — o esquema (4-4-2, 4-3-3, 4-2-3-1, 3-4-3, 3-5-2, 5-3-2) e o estilo
   (Equilibrado, Ofensivo, Defensivo, Contra-Ataque, Posse de Bola) aplicam
   percentuais de bônus/penalidade no ataque, na defesa e na posse.

3. **Gols esperados (λ)** — comparando o ataque de um time com a defesa do outro:

   ```
   λ = 1,20 × (ataque_do_time ÷ defesa_do_rival) ^ 3
   ```

   O 1,20 é a média aproximada de gols por time numa partida real. O expoente 3 faz
   a diferença de força pesar mais. Quem joga em casa ganha +6% de ataque.

4. **Sorteio dos gols** — com o λ pronto, o número de gols é sorteado pela
   **distribuição de Poisson** (algoritmo de Knuth), que é a distribuição usada em
   estatística para contar eventos raros num intervalo de tempo — exatamente o caso
   dos gols de uma partida.

5. **Eventos** — quem marcou (atacantes têm mais chance), em que minuto, e os cartões
   (0 a 4 amarelos por jogo; vermelho em cerca de 8% das partidas). O segundo amarelo do
   mesmo jogador vira vermelho, e quem é expulso não marca nem leva cartão depois.

6. **Posse de bola** — sai da diferença entre os meio-campos mais o ajuste do estilo,
   limitada entre 25% e 75%.

Quer deixar o jogo mais ou menos goleador? Mude as constantes no topo do `motor.php`:
`MEDIA_GOLS`, `PESO_DIFERENCA` e `BONUS_MANDANTE`.

---

## 9. Segurança e regras técnicas

- **Senhas** são gravadas com `password_hash()` do PHP e conferidas com `password_verify()`.
  Ninguém — nem você olhando o banco — consegue ler a senha de um usuário.
- **Sessões** usam cookie `HttpOnly` e o id da sessão é regenerado no login e a cada 30 minutos.
- Todas as páginas internas começam com `protege.php`, que barra quem não está logado.
- Todos os formulários têm **token CSRF**.
- Todas as consultas usam **prepared statements** (PDO), o que impede SQL Injection.
- Compra de pacote e crédito de moedas rodam dentro de **transações**, e o desconto usa
  `UPDATE ... WHERE saldo_moedas >= custo` — se o usuário clicar duas vezes bem rápido,
  a segunda compra não passa.
- A tela de resultado usa redirecionamento após a simulação, então apertar F5 não
  simula outra partida nem credita moedas de novo.

---

## 10. Problemas comuns

| Problema | Solução |
|---|---|
| "Não foi possível conectar ao banco de dados" | O MySQL não está ligado no XAMPP, ou usuário/senha em `config.php` estão errados. |
| A página aparece como texto/código | Você abriu o arquivo direto (`file:///...`). Precisa acessar por `http://localhost/...` com o Apache ligado. |
| "Loja indisponível no momento" | O `database.sql` não foi importado, ou foi importado só em parte. Importe de novo. |
| Escudos não aparecem | Confira se a pasta `img/escudos/` foi copiada junto com o resto do projeto. |
| Não consigo escalar o time | É preciso ter 11 jogadores **diferentes** na coleção. Compre mais pacotes na loja. |
| Estou sem moedas | Jogue partidas no modo **Meu Time** — só elas dão moedas (amistosos não dão). |

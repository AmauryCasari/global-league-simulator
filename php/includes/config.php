<?php
/* =====================================================================
   CONFIGURACAO DO BANCO DE DADOS
   ---------------------------------------------------------------------
   Este e o UNICO arquivo que voce provavelmente precisara editar.
   Se voce usa XAMPP com as configuracoes padrao, nao mude nada:
   o usuario e "root" e a senha e vazia ("").
   ===================================================================== */

/* Fuso horario do Brasil. Sem isso, date() usa o fuso padrao do servidor
   (geralmente UTC) e as datas gravadas no banco ficam com o horario errado. */
date_default_timezone_set('America/Sao_Paulo');

define('DB_HOST', '127.0.0.1');                 // servidor do MySQL
define('DB_PORT', 3306);                        // porta padrao do MySQL
define('DB_NOME', 'global_league_simulator');   // nome do banco criado pelo database.sql
define('DB_USUARIO', 'root');                   // usuario do MySQL
define('DB_SENHA', '');                         // senha do MySQL (vazia no XAMPP padrao)

/* Moedas que o jogador ganha em cada resultado (RF14).
   Amistoso do Modo Mundo NAO da moedas (RF12). */
define('MOEDAS_VITORIA', 30);
define('MOEDAS_EMPATE',  15);
define('MOEDAS_DERROTA',  5);

/* Saldo inicial de moedas de um usuario novo */
define('MOEDAS_INICIAIS', 100);

/* Pacotes da loja (RF7). Cada carta e sorteada entre os jogadores que
   podem sair no pacote (tabela pacotes_jogadores: nos pacotes de liga, na Copa
   do Mundo e no Prime, o elenco inteiro; na Libertadores, over 69 ou mais; na
   Champions, over 75 ou mais). Cada jogador entra no sorteio com um numero de
   "bilhetes" que depende da faixa do over dele -- mais bilhetes, mais
   chance. Na mesma abertura o jogador nao se repete.
   FAIXAS_OVER: onde comeca cada faixa (ate 74, 75-79, 80-84, 85-89, 90+).
   BILHETES_PACOTE: bilhetes de UM jogador em cada faixa, na mesma ordem.
   Pacote que nao aparece na lista usa o 'padrao' (pacotes de liga). */
define('FAIXAS_OVER', [0, 75, 80, 85, 90]);
define('BILHETES_PACOTE', [
    'padrao'           => [4, 8, 4, 2, 1],
    'Libertadores'     => [1, 5, 6, 4, 3],
    'Champions League' => [0, 2, 4, 4, 4],
    'Copa do Mundo'    => [1, 4, 6, 4, 3],
    'Prime'            => [0, 6, 5, 3, 2],
]);

/* Venda de jogadores da colecao: quantas moedas o usuario recebe por UMA
   carta, pelo over dele (a chave e o over minimo de cada faixa). Os valores
   ficam bem abaixo do preco dos pacotes (60 a 600 moedas por 3 cartas), para
   que comprar e vender nunca de lucro. */
define('VALOR_VENDA', [
    0  => 2,    // abaixo de 75 (elenco inicial)
    75 => 4,    // 75 a 79
    80 => 8,    // 80 a 84
    85 => 15,   // 85 a 89
    90 => 30,   // 90 a 95
    96 => 60,   // 96 ou mais (raridade Prime)
]);

/* A colecao nunca fica com menos jogadores DIFERENTES do que isto: com 16
   da para escalar 11 titulares e ter reservas. Vender copia repetida
   continua liberado, porque nao tira o jogador da colecao. */
define('MINIMO_JOGADORES_COLECAO', 16);

/* Campeonato do modo Meu Time (RF15): o clube do usuario e mais
   CAMPEONATO_RIVAIS clubes, todos contra todos (7 rivais = 7 rodadas).
   Os rivais sao sorteados entre os CAMPEONATO_CANDIDATOS clubes com a
   forca mais parecida com a do time do usuario. Cada jogo do usuario paga
   as moedas de sempre; no fim, os tres primeiros ganham um premio. */
define('CAMPEONATO_RIVAIS',     7);
define('CAMPEONATO_CANDIDATOS', 10);
define('PREMIO_CAMPEAO',  100);
define('PREMIO_VICE',      50);
define('PREMIO_TERCEIRO',  25);

/* Tempo (em segundos) sem carregar nenhuma pagina ate a sessao expirar
   sozinha. 1800 = 30 minutos. */
define('TEMPO_LIMITE_INATIVIDADE', 1800);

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

/* Tempo (em segundos) sem carregar nenhuma pagina ate a sessao expirar
   sozinha. 1800 = 30 minutos. */
define('TEMPO_LIMITE_INATIVIDADE', 1800);

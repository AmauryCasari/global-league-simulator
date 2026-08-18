<?php
/* =====================================================================
   PROTECAO DE PAGINA (RNF01 - Seguranca)
   ---------------------------------------------------------------------
   Toda pagina interna (menu, loja, colecao, simulacao...) comeca com:
       require_once 'php/includes/protege.php';
   Se nao houver usuario logado na sessao, o visitante e mandado de volta
   para a tela de login. Assim ninguem acessa dados de terceiros so
   digitando o endereco da pagina no navegador.
   ===================================================================== */

require_once __DIR__ . '/funcoes.php';

iniciarSessao();

if (!estaLogado()) {
    definirAvisoTexto('Você precisa entrar na sua conta para acessar esta página.', 'erro');
    irPara('index.php');
}

/* Regenera o id da sessao de tempos em tempos.
   Dificulta o roubo de sessao (session fixation). */
if (empty($_SESSION['ultima_regeneracao'])) {
    $_SESSION['ultima_regeneracao'] = time();
} elseif (time() - $_SESSION['ultima_regeneracao'] > 1800) { // 30 minutos
    session_regenerate_id(true);
    $_SESSION['ultima_regeneracao'] = time();
}

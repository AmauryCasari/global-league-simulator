<?php
/* =====================================================================
   SAIR DA CONTA
   Apaga a sessao inteira e volta para a tela de login.
   ===================================================================== */

require_once __DIR__ . '/php/includes/funcoes.php';
iniciarSessao();

$_SESSION = [];                 // limpa os dados da sessao

// apaga tambem o cookie de sessao no navegador
if (ini_get('session.use_cookies')) {
    $p = session_get_cookie_params();
    setcookie(session_name(), '', time() - 42000, $p['path'], $p['domain'], $p['secure'], $p['httponly']);
}

session_destroy();

iniciarSessao();                                    // sessao nova, so para o aviso
definirAvisoTexto('Você saiu da sua conta.', 'ok');
irPara('index.php');

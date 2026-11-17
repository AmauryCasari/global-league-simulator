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

/* Impede o navegador de guardar em cache (inclusive no "voltar"/"avancar")
   uma copia desta pagina protegida. Sem isso, depois de sair da conta,
   apertar o botao "Voltar" podia mostrar uma versao antiga da tela ainda
   com os dados do usuario, sem passar pelo servidor de novo -- o que
   parece um bug de seguranca mesmo nao sendo (a pagina real continua
   protegida, so a copia em cache do navegador que enganava). */
header('Cache-Control: no-store, no-cache, must-revalidate, max-age=0');
header('Pragma: no-cache');

if (!estaLogado()) {
    definirAvisoTexto('Você precisa entrar na sua conta para acessar esta página.', 'erro');
    irPara('index.php');
}

/* Timeout por inatividade (RNF01): se a pessoa ficar muito tempo sem
   carregar nenhuma pagina, a sessao expira sozinha, mesmo que o
   navegador continue aberto e com o cookie guardado. */
if (!empty($_SESSION['ultima_atividade'])
    && (time() - $_SESSION['ultima_atividade']) > TEMPO_LIMITE_INATIVIDADE) {
    session_unset();
    session_destroy();
    iniciarSessao();
    definirAvisoTexto('Sua sessão expirou por inatividade. Entre novamente.', 'erro');
    irPara('index.php');
}
$_SESSION['ultima_atividade'] = time();

/* A sessao pode dizer "logado" mesmo que o usuario nao exista mais no
   banco (ex.: a conta foi apagada, ou o banco foi restaurado de um
   backup mais antigo). Sem essa checagem, as telas internas tentam usar
   um usuario que veio vazio do banco e quebram com erro de PHP, em vez
   de mandar a pessoa de volta para o login como deveria. */
if (!usuarioAtual()) {
    session_unset();
    session_destroy();
    iniciarSessao();
    definirAvisoTexto('Sua sessão expirou. Entre novamente.', 'erro');
    irPara('index.php');
}

/* Pacote comprado e ainda nao revelado: o usuario so sai da abertura do
   pacote depois de ver todas as cartas (ver abrir_pacote.php). Qualquer outra
   tela -- inclusive pelo botao Voltar do navegador -- traz ele de volta. */
if (!empty($_SESSION['pacote_aberto']) && basename($_SERVER['SCRIPT_NAME']) !== 'abrir_pacote.php') {
    definirAvisoTexto('Revele as cartas do pacote antes de sair.', 'erro');
    irPara('abrir_pacote.php');
}

/* Regenera o id da sessao de tempos em tempos.
   Dificulta o roubo de sessao (session fixation). */
if (empty($_SESSION['ultima_regeneracao'])) {
    $_SESSION['ultima_regeneracao'] = time();
} elseif (time() - $_SESSION['ultima_regeneracao'] > 1800) { // 30 minutos
    session_regenerate_id(true);
    $_SESSION['ultima_regeneracao'] = time();
}

<?php
/* =====================================================================
   [MODO MUNDO] TELA DA ESCOLHA DO TIME (Figura 17) - RF10
   Selects de Pais e Time + botao "Confirmar".
   Ao lado, o sistema mostra escudo, nome, pais e o elenco do time
   selecionado (os tres itens exigidos pelo RF10).
   Msg10: "Time definido com sucesso para a partida" / "Erro ao carregar as equipes"
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';

// Esta tela pertence ao Modo Mundo
if (($_SESSION['modo_jogo'] ?? '') !== 'Mundo') {
    $_SESSION['modo_jogo'] = 'Mundo';
}

/* ---- Carrega times e elencos do banco ------------------------------ */
try {
    $times = conectar()
        ->query('SELECT id_time_real, nome_time, escudo, pais_origem, tipo, nivel_forca
                 FROM times_reais WHERE disponivel_mundo = 1
                 ORDER BY pais_origem, nome_time')
        ->fetchAll();

    $todosJogadores = conectar()
        ->query('SELECT id_jogador, id_time_real, nome, posicao, raridade, forca_geral
                 FROM jogadores ORDER BY forca_geral DESC')
        ->fetchAll();
} catch (PDOException $e) {
    definirAviso('Msg10', 'erro');          // "Erro ao carregar as equipes"
    irPara('modo.php');
}

if (empty($times)) {
    definirAviso('Msg10', 'erro');
    irPara('modo.php');
}

/* ---- Confirmacao da escolha ---------------------------------------- */
if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    if (!validarCsrf()) {
        definirAvisoTexto('Sessão expirada. Tente novamente.', 'erro');
        irPara('mundo_time.php');
    }

    $idEscolhido = (int) ($_POST['id_time_real'] ?? 0);

    // Confere se o id enviado existe mesmo na lista (nao confiar no navegador)
    $valido = false;
    foreach ($times as $t) {
        if ((int) $t['id_time_real'] === $idEscolhido) { $valido = true; break; }
    }

    if (!$valido) {
        definirAviso('Msg10', 'erro');
        irPara('mundo_time.php');
    }

    $_SESSION['time_escolhido'] = $idEscolhido;
    unset($_SESSION['adversario_escolhido']);

    definirAviso('Msg10', 'ok');            // "Time definido com sucesso para a partida"
    irPara('mundo_adversario.php');
}

/* ---- Agrupa os jogadores por time para enviar ao JavaScript -------- */
$elencos = [];
foreach ($todosJogadores as $j) {
    $elencos[(int) $j['id_time_real']][] = [
        'nome'     => $j['nome'],
        'posicao'  => $j['posicao'],
        'raridade' => $j['raridade'],
        'forca'    => (int) $j['forca_geral'],
    ];
}

$tituloPagina  = 'Escolha do time';
$mostrarVoltar = 'modo.php';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Escolha o seu time</h1>

<?php
$acaoForm = 'mundo_time.php';
require __DIR__ . '/php/includes/seletor_times.php';
?>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

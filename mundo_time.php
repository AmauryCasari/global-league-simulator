<?php
/* =====================================================================
   [MODO MUNDO] TELA DA ESCOLHA DO TIME (Figura 17) - RF10
   Filtro por liga e grade com os escudos dos times + botao "Confirmar".
   Ao clicar num time, o sistema mostra escudo, nome, pais e a escalacao
   base dele (ver php/includes/seletor_times.php).
   Msg10: "Time definido com sucesso para a partida" / "Erro ao carregar as equipes"
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';

// Esta tela pertence ao Modo Mundo
if (($_SESSION['modo_jogo'] ?? '') !== 'Mundo') {
    $_SESSION['modo_jogo'] = 'Mundo';
}

/* ---- Carrega os times do banco -------------------------------------- */
try {
    $times = conectar()
        ->query('SELECT id_time_real, nome_time, escudo, pais_origem, tipo, nivel_forca, esquema_padrao, cor_principal, id_liga
                 FROM times_reais WHERE disponivel_mundo = 1
                 ORDER BY pais_origem, nome_time')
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

    /* Cada time ja comeca com o esquema que melhor encaixa no elenco dele
       (o usuario ainda pode trocar na tela da escalacao). */
    foreach ($times as $t) {
        if ((int) $t['id_time_real'] === $idEscolhido) {
            $_SESSION['esquema_tatico'] = $t['esquema_padrao'];
            break;
        }
    }

    definirAviso('Msg10', 'ok');            // "Time definido com sucesso para a partida"
    irPara('mundo_adversario.php');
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

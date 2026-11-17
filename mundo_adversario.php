<?php
/* =====================================================================
   [MODO MUNDO] TELA DA ESCOLHA DO ADVERSARIO (Figura 18) - RF12
   Configurar Amistoso: aqui o usuario escolhe MANUALMENTE o adversario.
   Importante: amistoso NAO gera recompensa em moedas (pos-condicao RF12).
   Msg12: "Adversário de amistoso definido com sucesso"
        / "Erro ao carregar as equipes adversárias"
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';

// Precisa ter escolhido o proprio time antes (RF10)
if (empty($_SESSION['time_escolhido'])) {
    definirAviso('Msg10', 'erro');
    irPara('mundo_time.php');
}

$idMeuTime = (int) $_SESSION['time_escolhido'];

/* Esta tela pertence ao Modo Mundo. O usuario pode chegar aqui depois de
   passar pelo Meu Time (ex.: botao "Outro adversario" de um amistoso aberto
   pelo historico); sem isso, o amistoso seria jogado com o clube do Meu Time. */
$_SESSION['modo_jogo'] = 'Mundo';

/* ---- Carrega as equipes adversarias (todas menos a minha) ---------- */
try {
    $consulta = conectar()->prepare(
        'SELECT id_time_real, nome_time, escudo, pais_origem, tipo, nivel_forca, esquema_padrao, cor_principal, id_liga
         FROM times_reais WHERE id_time_real <> ? AND disponivel_mundo = 1
         ORDER BY pais_origem, nome_time'
    );
    $consulta->execute([$idMeuTime]);
    $times = $consulta->fetchAll();

    $meuTime = conectar()->prepare('SELECT * FROM times_reais WHERE id_time_real = ?');
    $meuTime->execute([$idMeuTime]);
    $meuTime = $meuTime->fetch();
} catch (PDOException $e) {
    definirAviso('Msg12', 'erro');          // "Erro ao carregar as equipes adversárias"
    irPara('mundo_time.php');
}

if (empty($times) || !$meuTime) {
    definirAviso('Msg12', 'erro');
    irPara('mundo_time.php');
}

/* ---- Confirmacao do adversario ------------------------------------- */
if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    if (!validarCsrf()) {
        definirAvisoTexto('Sessão expirada. Tente novamente.', 'erro');
        irPara('mundo_adversario.php');
    }

    $idAdversario = (int) ($_POST['id_time_real'] ?? 0);

    $valido = false;
    foreach ($times as $t) {
        if ((int) $t['id_time_real'] === $idAdversario) { $valido = true; break; }
    }

    if (!$valido) {
        definirAviso('Msg12', 'erro');
        irPara('mundo_adversario.php');
    }

    $_SESSION['adversario_escolhido'] = $idAdversario;
    unset($_SESSION['tatica_adversario']);                // a tatica dele e a do time escolhido agora
    $_SESSION['tipo_partida']         = 'Amistoso';   // nao paga moedas

    definirAviso('Msg12', 'ok');            // "Adversário de amistoso definido com sucesso"
    irPara('escalacao.php');
}

$tituloPagina  = 'Escolha do adversário';
$mostrarVoltar = 'mundo_time.php';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Escolha o adversário</h1>

<?php
$acaoForm = 'mundo_adversario.php';
$meuTimeCartao = $meuTime;   // mostra o cartao do seu time ao lado do adversario
require __DIR__ . '/php/includes/seletor_times.php';
?>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

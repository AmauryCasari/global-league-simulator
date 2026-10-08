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

/* ---- Carrega as equipes adversarias (todas menos a minha) ---------- */
try {
    $consulta = conectar()->prepare(
        'SELECT id_time_real, nome_time, escudo, pais_origem, tipo, nivel_forca
         FROM times_reais WHERE id_time_real <> ? AND disponivel_mundo = 1
         ORDER BY pais_origem, nome_time'
    );
    $consulta->execute([$idMeuTime]);
    $times = $consulta->fetchAll();

    $todosJogadores = conectar()
        ->query('SELECT id_jogador, id_time_real, nome, posicao, raridade, forca_geral
                 FROM jogadores ORDER BY forca_geral DESC')
        ->fetchAll();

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
    $_SESSION['tipo_partida']         = 'Amistoso';   // nao paga moedas

    definirAviso('Msg12', 'ok');            // "Adversário de amistoso definido com sucesso"
    irPara('escalacao.php');
}

$elencos = [];
foreach ($todosJogadores as $j) {
    $elencos[(int) $j['id_time_real']][] = [
        'nome'     => $j['nome'],
        'posicao'  => $j['posicao'],
        'raridade' => $j['raridade'],
        'forca'    => (int) $j['forca_geral'],
    ];
}

$tituloPagina  = 'Escolha do adversário';
$mostrarVoltar = 'mundo_time.php';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Escolha o adversário</h1>
<p class="subtitulo">
    Amistoso do <strong><?= h($meuTime['nome_time']) ?></strong>.
    Atenção: partidas amistosas <strong>não dão moedas</strong>.
</p>

<?php
$acaoForm = 'mundo_adversario.php';
require __DIR__ . '/php/includes/seletor_times.php';
?>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

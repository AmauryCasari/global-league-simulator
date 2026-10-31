<?php
/* =====================================================================
   [MODO MEU TIME] TELA DE CRIACAO DO TIME (Figura 24) - RF13
   Painel de identidade do clube:
      - Nome do Time (obrigatorio)
      - Escudo / Emblema (opcional - endereco de uma imagem na internet)
      - Cor Principal (opcional)
   Esta tela SO existe dentro do modo "Meu Time".
   Msg13: "Identidade do time definida com sucesso"
        / "Ação restrita ao modo 'Meu Time'"
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';

/* ---- A tela e restrita ao modo "Meu Time" (regra do RF13) ---------- */
if (($_SESSION['modo_jogo'] ?? '') !== 'Meu Time') {
    definirAviso('Msg13', 'erro');      // "Ação restrita ao modo 'Meu Time'"
    irPara('modo.php');
}

$clube = timeDoUsuario(idUsuario());    // null na primeira vez

if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    if (!validarCsrf()) {
        definirAvisoTexto('Sessão expirada. Tente novamente.', 'erro');
        irPara('criar_time.php');
    }

    $nomeTime = trim($_POST['nome_time'] ?? '');
    $escudo   = trim($_POST['escudo'] ?? '');
    $cor      = trim($_POST['cor_principal'] ?? '#C9962F');

    // ---- Nome e obrigatorio
    if ($nomeTime === '') {
        definirAvisoTexto('O nome do time é obrigatório.', 'erro');
        irPara('criar_time.php');
    }
    if (mb_strlen($nomeTime) > 100) {
        $nomeTime = mb_substr($nomeTime, 0, 100);
    }

    // ---- Escudo e opcional; se vier preenchido precisa ser um endereco valido
    if ($escudo !== '' && (!filter_var($escudo, FILTER_VALIDATE_URL) || !preg_match('#^https?://#i', $escudo))) {
        definirAvisoTexto('O endereço do escudo precisa começar com http:// ou https://.', 'erro');
        irPara('criar_time.php');
    }
    if ($escudo === '') {
        $escudo = 'escudo_padrao.webp';   // usa o escudo padrao do sistema
    }

    // ---- Cor e opcional; precisa estar no formato #RRGGBB
    if (!preg_match('/^#[0-9A-Fa-f]{6}$/', $cor)) {
        $cor = '#C9962F';
    }

    $banco = conectar();

    if ($clube) {
        // Ja tinha um clube: atualiza a identidade
        $atualiza = $banco->prepare(
            'UPDATE time_usuario SET nome_time = ?, escudo = ?, cor_principal = ?
             WHERE id_usuario = ?'
        );
        $atualiza->execute([$nomeTime, $escudo, $cor, idUsuario()]);
    } else {
        // Primeira vez: cria o clube
        $cria = $banco->prepare(
            'INSERT INTO time_usuario (id_usuario, nome_time, escudo, cor_principal, nivel_forca)
             VALUES (?, ?, ?, ?, ?)'
        );
        $cria->execute([idUsuario(), $nomeTime, $escudo, $cor, 0]);
    }

    definirAviso('Msg13', 'ok');        // "Identidade do time definida com sucesso"

    // Na primeira criacao, manda montar o elenco; depois volta para o painel
    irPara($clube ? 'meu_time.php' : 'gerenciar_time.php');
}

$tituloPagina  = $clube ? 'Editar meu time' : 'Criar meu time';
$mostrarVoltar = $clube ? 'meu_time.php' : 'modo.php';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<!-- Coluna estreita centralizada na pagina: o titulo acompanha a caixa,
     senao ele ficaria colado na esquerda e a caixa no meio (mesmo
     padrao usado em perfil.php). -->
<div class="coluna-centrada">

<h1><?= $clube ? 'Editar identidade do clube' : 'Crie o seu clube' ?></h1>
<p class="subtitulo">
    <?= $clube
        ? 'Altere o nome, o escudo ou a cor do seu time.'
        : 'Antes de jogar no modo Meu Time, defina a identidade do seu clube.' ?>
</p>

<div class="caixa">
    <form method="post" action="criar_time.php">
        <?php campoCsrf(); ?>

        <label for="nome_time">Nome do time <small>(obrigatório)</small></label>
        <input type="text" id="nome_time" name="nome_time" maxlength="100" required
               placeholder="ex: Real Fatec FC"
               value="<?= h($clube['nome_time'] ?? '') ?>">

        <label for="escudo">URL do escudo <small>(opcional)</small></label>
        <input type="url" id="escudo" name="escudo"
               placeholder="https://exemplo.com/escudo.png"
               value="<?= h(($clube && str_starts_with($clube['escudo'], 'http')) ? $clube['escudo'] : '') ?>">

        <label for="cor_principal">Cor principal</label>
        <input type="color" id="cor_principal" name="cor_principal"
               value="<?= h($clube['cor_principal'] ?? '#C9962F') ?>">

        <button type="submit" class="botao botao-largo">
            <?= $clube ? 'Salvar alterações' : 'Começar' ?>
        </button>
    </form>
</div>

</div><!-- /coluna-centrada -->

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

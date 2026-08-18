<?php
/* =====================================================================
   TELA DA ESCALACAO (Figura 19) - RF3 Configurar Tatica
   Mostra os 11 titulares (posicao / numero / forca) e permite trocar o
   esquema tatico e o estilo de jogo.
   No Modo Mundo o sistema escala automaticamente os melhores jogadores
   do time real escolhido; no Modo Meu Time quem escala e o usuario, na
   tela "Gerenciar Time".
   Msg3: "Tática e escalação definidas com sucesso"
       / "Escalação incompleta ou parâmetros ausentes"
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';
require_once __DIR__ . '/php/includes/campo.php';

$modo = $_SESSION['modo_jogo'] ?? '';

// No Modo Meu Time os titulares sao escolhidos manualmente
if ($modo === 'Meu Time') {
    irPara('gerenciar_time.php');
}

// Precisa ter escolhido time e adversario (RF10 e RF12)
if (empty($_SESSION['time_escolhido']) || empty($_SESSION['adversario_escolhido'])) {

    /* Se o time continua escolhido e so falta o adversario, o usuario
       provavelmente voltou para ca depois de a partida ja ter sido
       simulada. Nesse caso mantemos o time dele e pedimos so o novo
       adversario, em vez de jogar tudo fora e voltar para o inicio. */
    if (!empty($_SESSION['time_escolhido'])) {
        definirAvisoTexto(
            'Essa partida já foi simulada. Escolha um adversário para jogar de novo.', 'erro');
        irPara('mundo_adversario.php');
    }

    definirAviso('Msg3', 'erro');       // "Escalação incompleta ou parâmetros ausentes"
    irPara('mundo_time.php');
}

$idMeuTime     = (int) $_SESSION['time_escolhido'];
$idAdversario  = (int) $_SESSION['adversario_escolhido'];

// Dados dos dois times
$busca = conectar()->prepare('SELECT * FROM times_reais WHERE id_time_real = ?');
$busca->execute([$idMeuTime]);
$meuTime = $busca->fetch();

$busca->execute([$idAdversario]);
$adversario = $busca->fetch();

if (!$meuTime || !$adversario) {
    definirAviso('Msg10', 'erro');
    irPara('mundo_time.php');
}

/* ---- Esquema e estilo escolhidos ----------------------------------- */
$esquema = $_REQUEST['esquema'] ?? ($_SESSION['esquema_tatico'] ?? '4-4-2');
$estilo  = $_REQUEST['estilo']  ?? ($_SESSION['estilo_jogo']    ?? 'Equilibrado');

// Valida: so aceita valores que existem nas listas do sistema
if (!isset(ESQUEMAS[$esquema])) { $esquema = '4-4-2'; }
if (!isset(ESTILOS[$estilo]))   { $estilo  = 'Equilibrado'; }

/* ---- Monta a escalacao automatica do time real --------------------- */
$elenco    = jogadoresDoTime($idMeuTime);
$escalacao = montarEscalacaoAutomatica($elenco, $esquema);

/* ---- Confirmar a tatica (salva no banco) --------------------------- */
if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    if (!validarCsrf()) {
        definirAvisoTexto('Sessão expirada. Tente novamente.', 'erro');
        irPara('escalacao.php');
    }

    // Pre-condicao do RF3: precisa dos 11 titulares e dos parametros
    if (count($escalacao) < 11 || !isset(ESQUEMAS[$esquema]) || !isset(ESTILOS[$estilo])) {
        definirAviso('Msg3', 'erro');
        irPara('escalacao.php');
    }

    salvarEscalacao(idUsuario(), 'Mundo', $esquema, $estilo, array_column($escalacao, 'id_jogador'));

    $_SESSION['esquema_tatico'] = $esquema;
    $_SESSION['estilo_jogo']    = $estilo;

    definirAviso('Msg3', 'ok');     // "Tática e escalação definidas com sucesso"
    irPara('formacoes.php');
}

$tituloPagina  = 'Escalação';
$mostrarVoltar = 'mundo_adversario.php';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Escalação do <?= h($meuTime['nome_time']) ?></h1>
<p class="subtitulo">
    Escolha o esquema tático e o estilo de jogo. O sistema escala automaticamente
    os melhores jogadores do elenco para cada posição.
</p>

<!-- Trocar esquema/estilo: o formulario se envia sozinho ao mudar o select -->
<form method="get" action="escalacao.php" class="caixa" id="form-tatica">
    <div class="duas-colunas">
        <div>
            <label for="esquema">Esquema tático</label>
            <select id="esquema" name="esquema" onchange="document.getElementById('form-tatica').submit()">
                <?php foreach (array_keys(ESQUEMAS) as $opcao): ?>
                    <option value="<?= h($opcao) ?>" <?= $opcao === $esquema ? 'selected' : '' ?>>
                        <?= h($opcao) ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>
        <div>
            <label for="estilo">Estilo de jogo</label>
            <select id="estilo" name="estilo" onchange="document.getElementById('form-tatica').submit()">
                <?php foreach (ESTILOS as $nomeEstilo => $dados): ?>
                    <option value="<?= h($nomeEstilo) ?>" <?= $nomeEstilo === $estilo ? 'selected' : '' ?>>
                        <?= h($nomeEstilo) ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>
    </div>
    <p class="subtitulo" style="margin:14px 0 0">
        <strong><?= h($estilo) ?>:</strong> <?= h(ESTILOS[$estilo]['texto']) ?>
    </p>
</form>

<div class="duas-colunas">

    <div class="caixa">
        <h2><?= h($esquema) ?></h2>
        <?php desenharCampo($esquema, $escalacao); ?>
    </div>

    <div class="caixa">
        <h2>Titulares</h2>
        <ul class="lista-titulares">
            <?php foreach ($escalacao as $indice => $jogador): ?>
                <li>
                    <span>
                        <span class="lp"><?= (int) ($indice + 1) ?> · <?= h($jogador['vaga']['pos']) ?></span>
                        <?= h($jogador['nome']) ?>
                    </span>
                    <span><?= htmlForcaTitular($jogador) ?></span>
                </li>
            <?php endforeach; ?>
        </ul>

        <p class="subtitulo" style="margin-top:16px">
            Força média dos titulares: <strong style="color:var(--azul-claro)">
            <?= mediaForca($escalacao) ?></strong>
        </p>

        <form method="post" action="escalacao.php">
            <?php campoCsrf(); ?>
            <input type="hidden" name="esquema" value="<?= h($esquema) ?>">
            <input type="hidden" name="estilo"  value="<?= h($estilo) ?>">
            <button type="submit" class="botao botao-largo">Confirmar tática</button>
        </form>
    </div>

</div>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

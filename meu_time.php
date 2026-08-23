<?php
/* =====================================================================
   TELA DO "MEU TIME" (Figura 25)
   Painel do modo Meu Time, com os botoes "Jogar" e "Gerenciar Time".
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';

$_SESSION['modo_jogo'] = 'Meu Time';

$clube = timeDoUsuario(idUsuario());

// Ainda nao criou o clube? Vai para a tela de criacao (RF13)
if (!$clube) {
    irPara('criar_time.php');
}

// Situacao atual da escalacao
$escalacao      = carregarEscalacao(idUsuario(), 'Meu Time');
$totalTitulares = $escalacao ? count($escalacao['titulares']) : 0;
$escalacaoOk    = ($totalTitulares >= 11);

$totalCartas = count(jogadoresDaColecao(idUsuario()));

$tituloPagina  = 'Meu time';
$mostrarVoltar = 'modo.php';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<div class="caixa" style="display:flex;align-items:center;gap:20px;flex-wrap:wrap">
    <img src="<?= h(caminhoEscudo($clube['escudo'])) ?>" alt="Escudo"
         style="width:72px;height:72px;object-fit:contain;border-radius:8px"
         referrerpolicy="no-referrer" onerror="this.style.display='none'">
    <div>
        <h1 style="margin:0"><?= h($clube['nome_time']) ?></h1>
        <p class="subtitulo" style="margin:6px 0 0">
            Força do time: <strong style="color:var(--azul-claro)"><?= (int) $clube['nivel_forca'] ?></strong>
            &middot; <?= $totalCartas ?> carta(s) na coleção
            &middot; <span style="display:inline-block;width:14px;height:14px;border-radius:3px;
                          vertical-align:-2px;background:<?= h($clube['cor_principal']) ?>"></span>
        </p>
    </div>
    <a class="botao botao-cinza" style="margin-left:auto" href="criar_time.php">Editar identidade</a>
</div>

<?php if (!$escalacaoOk): ?>
    <div class="aviso aviso-erro">
        <?= h(msg('Msg3', 'erro')) ?> —
        você escalou <?= $totalTitulares ?> de 11 titulares.
        Use "Gerenciar Time" para completar a escalação antes de jogar.
    </div>
<?php endif; ?>

<div class="menu-botoes">

    <?php if ($escalacaoOk): ?>
        <form method="post" action="jogar_partida.php" style="display:contents">
            <?php campoCsrf(); ?>
            <button type="submit" class="menu-item" style="cursor:pointer">
                <span class="icone">&#9917;</span>
                <span class="menu-item-texto">
                    <span class="menu-item-titulo">Jogar</span>
                    <small>O sistema sorteia um adversário do seu nível e você ganha moedas</small>
                </span>
            </button>
        </form>
    <?php else: ?>
        <span class="menu-item" style="opacity:.5;cursor:not-allowed">
            <span class="icone">&#9917;</span>
            <span class="menu-item-texto">
                <span class="menu-item-titulo">Jogar</span>
                <small>Complete os 11 titulares para liberar</small>
            </span>
        </span>
    <?php endif; ?>

    <a class="menu-item" href="gerenciar_time.php">
        <span class="icone">&#128203;</span>
        <span class="menu-item-texto">
            <span class="menu-item-titulo">Gerenciar time</span>
            <small>Escolher os titulares, o esquema tático e o estilo de jogo</small>
        </span>
    </a>

    <a class="menu-item" href="loja.php">
        <span class="icone">&#128722;</span>
        <span class="menu-item-texto">
            <span class="menu-item-titulo">Loja</span>
            <small>Comprar mais jogadores</small>
        </span>
    </a>

    <a class="menu-item" href="colecao.php">
        <span class="icone">&#127183;</span>
        <span class="menu-item-texto">
            <span class="menu-item-titulo">Coleção</span>
            <small>Ver todas as suas cartas</small>
        </span>
    </a>

</div>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

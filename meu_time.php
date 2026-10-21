<?php
/* =====================================================================
   TELA DO "MEU TIME" (Figura 25)
   Painel do modo Meu Time, com os botoes "Jogar", "Campeonato" (RF15)
   e "Gerenciar Time".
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

<div class="menu-lista">

    <?php if ($escalacaoOk): ?>
        <form method="post" action="jogar_partida.php" style="display:contents">
            <?php campoCsrf(); ?>
            <button type="submit" class="menu-linha">
                <span class="menu-linha-icone">
                    <img src="img/menu_jogar.webp" alt="" width="64" height="64">
                </span>
                <span class="menu-linha-titulo">Jogar</span>
            </button>
        </form>
    <?php else: ?>
        <span class="menu-linha menu-linha-desativada">
            <span class="menu-linha-icone">
                <img src="img/menu_jogar.webp" alt="" width="64" height="64">
            </span>
            <span class="menu-linha-titulo">Jogar</span>
        </span>
    <?php endif; ?>

    <a class="menu-linha" href="campeonato.php">
        <span class="menu-linha-icone">
            <img src="img/menu_campeonato.webp" alt="" width="64" height="64">
        </span>
        <span class="menu-linha-titulo">Campeonato</span>
    </a>

    <a class="menu-linha" href="gerenciar_time.php">
        <span class="menu-linha-icone">
            <img src="img/menu_gerenciar.webp" alt="" width="64" height="64">
        </span>
        <span class="menu-linha-titulo">Gerenciar time</span>
    </a>

    <a class="menu-linha" href="loja.php">
        <span class="menu-linha-icone">
            <img src="img/menu_loja.webp" alt="" width="64" height="64">
        </span>
        <span class="menu-linha-titulo">Loja</span>
    </a>

    <a class="menu-linha" href="colecao.php">
        <span class="menu-linha-icone">
            <img src="img/menu_colecao.webp" alt="" width="64" height="64">
        </span>
        <span class="menu-linha-titulo">Coleção</span>
    </a>

</div>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

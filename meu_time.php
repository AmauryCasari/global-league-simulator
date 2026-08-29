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

<?php
$svg = 'fill="none" stroke="currentColor" stroke-width="1.6"
        stroke-linecap="round" stroke-linejoin="round" viewBox="0 0 24 24"';
?>

<div class="menu-lista">

    <?php if ($escalacaoOk): ?>
        <form method="post" action="jogar_partida.php" style="display:contents">
            <?php campoCsrf(); ?>
            <button type="submit" class="menu-linha">
                <span class="menu-linha-icone">
                    <svg <?= $svg ?>>
                        <circle cx="12" cy="12" r="9"/>
                        <path d="M12 7.4l3.7 2.7-1.4 4.4H9.7l-1.4-4.4z"/>
                        <path d="M12 3v4.4M20.6 10.1l-4.9 0M18.3 19.2l-2.9-4.7M5.7 19.2l2.9-4.7M3.4 10.1l4.9 0"/>
                    </svg>
                </span>
                <span class="menu-linha-titulo">Jogar</span>
            </button>
        </form>
    <?php else: ?>
        <span class="menu-linha menu-linha-desativada">
            <span class="menu-linha-icone">
                <svg <?= $svg ?>>
                    <circle cx="12" cy="12" r="9"/>
                    <path d="M12 7.4l3.7 2.7-1.4 4.4H9.7l-1.4-4.4z"/>
                    <path d="M12 3v4.4M20.6 10.1l-4.9 0M18.3 19.2l-2.9-4.7M5.7 19.2l2.9-4.7M3.4 10.1l4.9 0"/>
                </svg>
            </span>
            <span class="menu-linha-titulo">Jogar</span>
        </span>
    <?php endif; ?>

    <a class="menu-linha" href="gerenciar_time.php">
        <span class="menu-linha-icone">
            <svg <?= $svg ?>>
                <path d="M6.5 4.5h11a1 1 0 0 1 1 1V19a1 1 0 0 1-1 1h-11a1 1 0 0 1-1-1V5.5a1 1 0 0 1 1-1z"/>
                <path d="M9 4V3.4A1.4 1.4 0 0 1 10.4 2h3.2A1.4 1.4 0 0 1 15 3.4V4"/>
                <path d="M8.5 10h7M8.5 13.5h7M8.5 17h4.5"/>
            </svg>
        </span>
        <span class="menu-linha-titulo">Gerenciar time</span>
    </a>

    <a class="menu-linha" href="loja.php">
        <span class="menu-linha-icone">
            <svg <?= $svg ?>>
                <path d="M5.5 8h13l-1.1 12.5H6.6z"/>
                <path d="M9 8V5.8a3 3 0 0 1 6 0V8"/>
            </svg>
        </span>
        <span class="menu-linha-titulo">Loja</span>
    </a>

    <a class="menu-linha" href="colecao.php">
        <span class="menu-linha-icone">
            <svg <?= $svg ?>>
                <rect x="3.2" y="7" width="12" height="14" rx="1.6"/>
                <path d="M7.6 7V4.6A1.6 1.6 0 0 1 9.2 3h9.6a1.6 1.6 0 0 1 1.6 1.6V17a1.6 1.6 0 0 1-1.6 1.6h-3.6"/>
            </svg>
        </span>
        <span class="menu-linha-titulo">Coleção</span>
    </a>

</div>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

<?php
/* =====================================================================
   TELA DO MENU (Figura 15)
   Botoes principais: Jogar, Loja e Colecao.
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';   // exige estar logado

$usuario = usuarioAtual();

$tituloPagina = 'Menu';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Olá, <?= h($usuario['nome_usuario']) ?>!</h1>
<p class="subtitulo">Escolha o que você quer fazer.</p>

<?php
/* Icones desenhados em SVG (traco), no lugar de emoji: ficam na cor do
   tema, no tamanho certo e iguais em qualquer sistema. */
$svg = 'fill="none" stroke="currentColor" stroke-width="1.6"
        stroke-linecap="round" stroke-linejoin="round" viewBox="0 0 24 24"';
?>

<a class="menu-hero" href="modo.php">
    <span class="menu-hero-icone">
        <svg <?= $svg ?>>
            <circle cx="12" cy="12" r="9"/>
            <path d="M12 7.4l3.7 2.7-1.4 4.4H9.7l-1.4-4.4z"/>
            <path d="M12 3v4.4M20.6 10.1l-4.9 0M18.3 19.2l-2.9-4.7M5.7 19.2l2.9-4.7M3.4 10.1l4.9 0"/>
        </svg>
    </span>
    <span class="menu-hero-texto">
        <span class="menu-hero-titulo">Jogar</span>
        <span class="menu-hero-sub">Escolher o modo e simular uma partida</span>
    </span>
    <span class="menu-hero-seta">
        <svg <?= $svg ?>><path d="M5 12h13M12.5 6l6 6-6 6"/></svg>
    </span>
</a>

<div class="menu-grade">

    <a class="menu-card" href="loja.php">
        <span class="menu-card-num">01</span>
        <span class="menu-card-icone">
            <svg <?= $svg ?>>
                <path d="M5.5 8h13l-1.1 12.5H6.6z"/>
                <path d="M9 8V5.8a3 3 0 0 1 6 0V8"/>
            </svg>
        </span>
        <span class="menu-card-titulo">Loja</span>
        <span class="menu-card-sub">Comprar pacotes de jogadores</span>
    </a>

    <a class="menu-card" href="colecao.php">
        <span class="menu-card-num">02</span>
        <span class="menu-card-icone">
            <svg <?= $svg ?>>
                <rect x="3.2" y="7" width="12" height="14" rx="1.6"/>
                <path d="M7.6 7V4.6A1.6 1.6 0 0 1 9.2 3h9.6a1.6 1.6 0 0 1 1.6 1.6V17a1.6 1.6 0 0 1-1.6 1.6h-3.6"/>
            </svg>
        </span>
        <span class="menu-card-titulo">Coleção</span>
        <span class="menu-card-sub">Ver as cartas que você já tem</span>
    </a>

    <a class="menu-card" href="historico.php">
        <span class="menu-card-num">03</span>
        <span class="menu-card-icone">
            <svg <?= $svg ?>>
                <circle cx="12" cy="12" r="9"/>
                <path d="M12 6.8V12l3.6 2.1"/>
            </svg>
        </span>
        <span class="menu-card-titulo">Histórico</span>
        <span class="menu-card-sub">Partidas que você já simulou</span>
    </a>

    <a class="menu-card" href="perfil.php">
        <span class="menu-card-num">04</span>
        <span class="menu-card-icone">
            <svg <?= $svg ?>>
                <circle cx="12" cy="8.4" r="3.7"/>
                <path d="M4.8 20.4c0-3.9 3.2-6.3 7.2-6.3s7.2 2.4 7.2 6.3"/>
            </svg>
        </span>
        <span class="menu-card-titulo">Perfil</span>
        <span class="menu-card-sub">Alterar seus dados de usuário</span>
    </a>

</div>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

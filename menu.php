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

<div class="menu-lista">

    <a class="menu-linha" href="modo.php">
        <span class="menu-linha-icone">
            <img src="img/menu_jogar.webp" alt="" width="64" height="64">
        </span>
        <span class="menu-linha-titulo">Jogar</span>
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

    <a class="menu-linha" href="historico.php">
        <span class="menu-linha-icone">
            <img src="img/menu_historico.webp" alt="" width="64" height="64">
        </span>
        <span class="menu-linha-titulo">Histórico</span>
    </a>

    <a class="menu-linha" href="perfil.php">
        <span class="menu-linha-icone">
            <img src="img/menu_perfil.webp" alt="" width="64" height="64">
        </span>
        <span class="menu-linha-titulo">Perfil</span>
    </a>

</div>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

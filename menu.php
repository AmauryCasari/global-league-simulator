<?php
/* =====================================================================
   TELA DO MENU (Figura 15)
   Botoes principais: Jogar, Historico e Perfil. A Loja e a Colecao ficam
   no painel do Meu Time, que e o modo onde as cartas sao usadas.
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';   // exige estar logado

$usuario = usuarioAtual();

$tituloPagina = 'Menu';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Olá, <?= h($usuario['nome_usuario']) ?>!</h1>

<?php /* Tres destinos so: cada um vira um bloco grande, lado a lado. */ ?>
<div class="menu-principal">

    <a class="menu-bloco" href="modo.php">
        <span class="menu-bloco-icone"><img src="img/menu_jogar.webp?v=2" alt="" width="120" height="120"></span>
        <span class="menu-bloco-titulo">Jogar</span>
    </a>

    <a class="menu-bloco" href="historico.php">
        <span class="menu-bloco-icone"><img src="img/menu_historico.webp?v=2" alt="" width="120" height="120"></span>
        <span class="menu-bloco-titulo">Histórico</span>
    </a>

    <a class="menu-bloco" href="perfil.php">
        <span class="menu-bloco-icone"><img src="img/menu_perfil.webp" alt="" width="120" height="120"></span>
        <span class="menu-bloco-titulo">Perfil</span>
    </a>

</div>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

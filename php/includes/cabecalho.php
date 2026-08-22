<?php
/* =====================================================================
   CABECALHO PADRAO DE TODAS AS TELAS INTERNAS
   Antes de dar require neste arquivo, defina:
       $tituloPagina  -> texto que aparece na aba do navegador
       $mostrarVoltar -> (opcional) endereco do botao "Voltar"
   ===================================================================== */

$tituloPagina  = $tituloPagina  ?? 'Global League Simulator';
$mostrarVoltar = $mostrarVoltar ?? null;
$usuarioLogado = estaLogado() ? usuarioAtual() : null;
?>
<!DOCTYPE html>
<html lang="pt-br">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?= h($tituloPagina) ?> | Global League Simulator</title>
    <link rel="stylesheet" href="css/fontes.css">
    <link rel="stylesheet" href="css/estilo.css?v=13">
</head>
<body>

<header class="topo">
    <a class="topo-marca" href="menu.php">GLOBAL LEAGUE SIMULATOR</a>

    <?php if ($usuarioLogado): ?>
        <div class="topo-usuario">
            <span class="moedas" title="Suas moedas virtuais">
                <span class="moeda-icone">&#9679;</span>
                <?= (int) $usuarioLogado['saldo_moedas'] ?>
            </span>
            <a href="perfil.php" class="topo-link topo-perfil">
                <img src="<?= h(caminhoFotoPerfil($usuarioLogado)) ?>" alt="" class="topo-avatar" width="30" height="30">
                <?= h($usuarioLogado['nome_usuario']) ?>
            </a>
            <a href="logout.php" class="topo-link topo-sair">Sair</a>
        </div>
    <?php endif; ?>
</header>

<main class="conteudo">
    <?php if ($mostrarVoltar): ?>
        <a class="botao-voltar" href="<?= h($mostrarVoltar) ?>">&#8592; Voltar</a>
    <?php endif; ?>

    <?php exibirAviso(); // mostra a Msg guardada na sessao, se houver ?>

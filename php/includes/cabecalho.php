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
    <link rel="stylesheet" href="css/estilo.css?v=15">
    <script>
    /* Se esta pagina foi restaurada do cache de navegacao do proprio
       navegador (o "bfcache" usado nos botoes Voltar/Avancar), forca um
       recarregamento de verdade. Sem isso, em navegadores como o Chrome,
       o Cache-Control: no-store (que ja mandamos no cabecalho HTTP para
       paginas protegidas) nao impede sozinho que uma copia antiga da
       tela -- de quando o usuario ainda estava logado, por exemplo --
       reapareca ao apertar Voltar, porque o bfcache guarda a pagina
       inteira em memoria e e um mecanismo separado do cache HTTP normal.
       O evento "pageshow" com persisted=true e como se detecta isso. */
    window.addEventListener('pageshow', function (evento) {
        if (evento.persisted) {
            location.reload();
        }
    });
    </script>
</head>
<body>

<header class="topo">
    <a class="topo-marca" href="menu.php">GLOBAL LEAGUE SIMULATOR</a>

    <?php if ($usuarioLogado): ?>
        <div class="topo-usuario">
            <span class="moedas" title="Suas moedas virtuais">
                <img src="https://cdn-icons-png.flaticon.com/512/1175/1175277.png" alt="" class="moeda-icone">
                <?= (int) $usuarioLogado['saldo_moedas'] ?>
            </span>
            <a href="perfil.php" class="topo-link topo-perfil">
                <img src="<?= h(caminhoFotoPerfil($usuarioLogado)) ?>" alt="" class="topo-avatar" width="30" height="30" referrerpolicy="no-referrer">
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

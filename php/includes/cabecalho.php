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

/* Paginas de login/cadastro podem pedir uma classe no <body> (ver
   index.php e cadastro.php) para ligar o cenario de estadio decorativo
   sem afetar as telas internas do sistema. */
$corpoClasse = $corpoClasse ?? '';
?>
<!DOCTYPE html>
<html lang="pt-br">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?= h($tituloPagina) ?> | Global League Simulator</title>
    <link rel="stylesheet" href="css/fontes.css?v=4">
    <link rel="stylesheet" href="css/estilo.css?v=134">
    <?php /* geral.js vem antes dos scripts de cada tela, que usam as funcoes dele */ ?>
    <script src="js/geral.js?v=3"></script>
    <script>
    /* Impede esta pagina de ficar no "bfcache" (o cache de navegacao usado
       nos botoes Voltar/Avancar, que guarda a pagina inteira em memoria).
       O Chrome trata a simples presenca de um listener de "unload" como
       sinal de que a pagina nao deve ir para esse cache -- e assim o
       botao Voltar precisa buscar a pagina de novo no servidor, sem nem
       chegar a mostrar uma copia antiga na tela (nem por um instante). */
    window.addEventListener('unload', function () {});

    /* Reforco para os navegadores onde o truque acima nao for suficiente
       (ex.: Firefox e Safari ainda podem guardar a pagina no bfcache mesmo
       com o listener de unload). Se mesmo assim uma copia em cache for
       restaurada, isto forca um recarregamento de verdade assim que ela
       aparecer -- sem esperar clique nenhum do usuario. */
    window.addEventListener('pageshow', function (evento) {
        if (evento.persisted) {
            location.reload();
        }
    });
    </script>
</head>
<body<?= $corpoClasse ? ' class="' . h($corpoClasse) . '"' : '' ?>>

<?php if ($corpoClasse === 'tela-auth'): ?>
<!-- Cenario decorativo do estadio (so nas telas de login/cadastro).
     Foto real, baixada para /img (funciona sem internet na
     apresentacao), com um degrade escurecendo por cima para o card de
     login continuar legivel. -->
<div class="cena-estadio" aria-hidden="true">
    <img src="img/fundo_estadio.webp" alt="">
</div>
<?php endif; ?>

<header class="topo">
    <a class="topo-marca" href="<?= $usuarioLogado ? 'menu.php' : 'index.php' ?>">GLOBAL LEAGUE SIMULATOR</a>

    <?php if ($usuarioLogado): ?>
        <div class="topo-usuario">
            <span class="moedas" title="Suas moedas virtuais">
                <img src="img/moeda.webp?v=2" alt="" class="moeda-icone">
                <?= (int) $usuarioLogado['saldo_moedas'] ?>
            </span>
            <a href="perfil.php" class="topo-link topo-perfil">
                <img src="<?= h(caminhoFotoPerfil($usuarioLogado)) ?>" alt="" class="topo-avatar" width="40" height="40" referrerpolicy="no-referrer"
                     onerror="this.onerror=null;this.src='img/avatar.webp'">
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

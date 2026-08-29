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
    <link rel="stylesheet" href="css/fontes.css">
    <link rel="stylesheet" href="css/estilo.css?v=23">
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
     Um unico SVG de fundo: arquibancada, refletores, gramado desfocado,
     jogadores em silhueta e uma bola -- tudo desenhado, sem foto. -->
<div class="cena-estadio" aria-hidden="true">
    <svg viewBox="0 0 1600 900" preserveAspectRatio="xMidYMid slice">
        <defs>
            <linearGradient id="ceuGrad" x1="0" y1="0" x2="0" y2="1">
                <stop offset="0" stop-color="#0a0b09"/>
                <stop offset="1" stop-color="#1c1f19"/>
            </linearGradient>
            <linearGradient id="gramaGrad" x1="0" y1="0" x2="0" y2="1">
                <stop offset="0" stop-color="#15201d"/>
                <stop offset="1" stop-color="#0a0b09"/>
            </linearGradient>
            <radialGradient id="luzA" cx="0.5" cy="0" r="0.9">
                <stop offset="0" stop-color="#f2d98a" stop-opacity=".4"/>
                <stop offset="1" stop-color="#f2d98a" stop-opacity="0"/>
            </radialGradient>
            <radialGradient id="luzB" cx="0.5" cy="0" r="0.9">
                <stop offset="0" stop-color="#e9e5d9" stop-opacity=".22"/>
                <stop offset="1" stop-color="#e9e5d9" stop-opacity="0"/>
            </radialGradient>
            <radialGradient id="vinheta" cx="0.5" cy="0.6" r="0.75">
                <stop offset="0"   stop-color="#0a0b09" stop-opacity="0"/>
                <stop offset="0.7" stop-color="#0a0b09" stop-opacity=".2"/>
                <stop offset="1"   stop-color="#0a0b09" stop-opacity=".6"/>
            </radialGradient>
            <filter id="desfoque"><feGaussianBlur stdDeviation="6"/></filter>
            <filter id="desfoqueLeve"><feGaussianBlur stdDeviation="2.5"/></filter>
        </defs>

        <!-- ceu -->
        <rect x="0" y="0" width="1600" height="620" fill="url(#ceuGrad)"/>

        <!-- arquibancada: silhueta irregular nos cantos superiores -->
        <g fill="#000" opacity=".55">
            <path d="M0,120 L60,100 L120,130 L180,95 L240,125 L300,90 L360,120 L420,85 L480,115 L520,95 L520,0 L0,0 Z"/>
            <path d="M1600,120 L1540,100 L1480,130 L1420,95 L1360,125 L1300,90 L1240,120 L1180,85 L1120,115 L1080,95 L1080,0 L1600,0 Z"/>
        </g>

        <!-- refletores: feixes de luz vindos do topo -->
        <polygon points="140,0 340,0 620,600 480,600" fill="url(#luzA)"/>
        <polygon points="1460,0 1260,0 980,600 1120,600" fill="url(#luzA)"/>
        <polygon points="560,0 700,0 780,600 700,600" fill="url(#luzB)"/>
        <polygon points="1040,0 900,0 820,600 900,600" fill="url(#luzB)"/>
        <g fill="#000" opacity=".5">
            <rect x="235" y="40" width="10" height="90"/>
            <rect x="1355" y="40" width="10" height="90"/>
        </g>

        <!-- gramado desfocado, com a linha do meio e o circulo central -->
        <rect x="0" y="600" width="1600" height="300" fill="url(#gramaGrad)"/>
        <g filter="url(#desfoque)" opacity=".5" stroke="#cfd6c8" stroke-width="3" fill="none">
            <line x1="0" y1="660" x2="1600" y2="660"/>
            <circle cx="800" cy="660" r="90"/>
        </g>

        <!-- jogadores em silhueta, ao longe -->
        <g filter="url(#desfoqueLeve)" fill="#000" opacity=".55">
            <path d="M300,720 q6,-30 -4,-46 q-8,-12 2,-22 q10,-8 18,2 q8,14 -2,24 q10,18 4,42 q-2,10 -18,0z"/>
            <path d="M980,750 q7,-32 -3,-50 q-9,-13 3,-24 q11,-9 20,2 q9,15 -2,26 q11,20 4,46 q-3,11 -22,0z"/>
            <path d="M1180,710 q6,-28 -4,-44 q-8,-11 2,-20 q9,-8 17,2 q8,13 -2,22 q9,17 4,40 q-2,9 -17,0z"/>
        </g>

        <!-- bola decorativa -->
        <g transform="translate(1470,780) rotate(-12)" opacity=".85" stroke="#8e9287" stroke-width="1.8" fill="none">
            <circle cx="0" cy="0" r="34"/>
            <path d="M0,-34 L10,-14 L32,-10 M0,-34 L-10,-14 L-32,-10 M10,-14 L0,6 L-10,-14 M0,6 L8,26 M0,6 L-8,26"/>
        </g>

        <!-- vinheta: mantem o centro legivel para o card de login -->
        <rect x="0" y="0" width="1600" height="900" fill="url(#vinheta)"/>
    </svg>
</div>
<?php endif; ?>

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

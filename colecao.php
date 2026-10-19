<?php
/* =====================================================================
   TELA DA COLECAO (Figura 22) - RF8 Visualizar Colecao de Jogadores
   Exibe: Nome, Posicao, Raridade e Quantidade de copias obtidas.
   Tem filtro por posicao, feito em JavaScript puro (sem recarregar).
   Msg8: "Coleção de jogadores exibida em tela" / "Coleção vazia"
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';

$colecao = jogadoresDaColecao(idUsuario());

// Posicoes que o usuario realmente tem (para montar os botoes de filtro)
$posicoesDisponiveis = array_values(array_unique(array_column($colecao, 'posicao')));

$tituloPagina  = 'Coleção';
$mostrarVoltar = 'menu.php';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Minha coleção</h1>

<?php if (empty($colecao)): ?>

    <div class="aviso aviso-erro"><?= h(msg('Msg8', 'erro')) ?></div>
    <div class="caixa-vazia">
        Você ainda não tem nenhuma carta.<br><br>
        <a class="botao" href="loja.php">Ir para a loja</a>
    </div>

<?php else: ?>

    <div class="aviso aviso-ok"><?= h(msg('Msg8', 'ok')) ?></div>

    <p class="subtitulo subtitulo-grande">
        <?= count($colecao) ?> jogador(es) diferente(s) &middot;
        <?= array_sum(array_column($colecao, 'quantidade_copias')) ?> carta(s) no total.
    </p>

    <!-- Filtro por posicao (RF8) -->
    <div class="filtros" id="filtros-posicao">
        <button type="button" class="filtro ativo" data-posicao="todas">Todas</button>
        <?php foreach ($posicoesDisponiveis as $posicao): ?>
            <button type="button" class="filtro" data-posicao="<?= h($posicao) ?>">
                <?= h($posicao) ?>
            </button>
        <?php endforeach; ?>
    </div>

    <div class="grade-cartas" id="grade-colecao">
        <?php foreach ($colecao as $carta): ?>
            <div class="carta <?= h(classeRaridade($carta['raridade'])) ?>"
                 data-posicao="<?= h($carta['posicao']) ?>">

                <?php if ((int) $carta['quantidade_copias'] > 1): ?>
                    <span class="copias">x<?= (int) $carta['quantidade_copias'] ?></span>
                <?php endif; ?>

                <span class="selo"><?= h(rotuloRaridade($carta['raridade'])) ?></span>
                <div class="forca"><?= (int) $carta['forca_geral'] ?></div>
                <div class="nome"><?= h($carta['nome']) ?></div>
                <div class="pos"><?= h($carta['posicao']) ?> — <?= h(nomePosicao($carta['posicao'])) ?></div>
                <?php if (!empty($carta['posicoes_secundarias'])): ?>
                    <div class="pos-sec">tb. joga: <?= h(implode(' / ', $carta['posicoes_secundarias'])) ?></div>
                <?php endif; ?>
            </div>
        <?php endforeach; ?>
    </div>

    <script src="js/colecao.js?v=2"></script>

<?php endif; ?>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

<?php
/* =====================================================================
   ABERTURA DO PACOTE - pos-condicao do RF7
   "saldo debitado e pacote é aberto revelando os jogadores ganhos".
   As cartas aparecem uma a uma, com uma animacao simples feita em
   JavaScript puro (js/abrir_pacote.js).
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';

// Os dados vem da compra feita em loja.php
if (empty($_SESSION['pacote_aberto'])) {
    irPara('loja.php');
}

$pacoteAberto = $_SESSION['pacote_aberto'];
unset($_SESSION['pacote_aberto']);   // so pode abrir uma vez

$tituloPagina = 'Pacote aberto';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Pacote <?= h($pacoteAberto['nome_pacote']) ?></h1>
<p class="subtitulo">Clique nas cartas para revelar os jogadores que você ganhou.</p>

<div class="caixa">
    <div class="grade-cartas" id="cartas-pacote">
        <?php foreach ($pacoteAberto['cartas'] as $i => $carta): ?>
            <div class="carta <?= h(classeRaridade($carta['raridade'])) ?> carta-virada"
                 data-indice="<?= (int) $i ?>">
                <span class="selo"><?= h(rotuloRaridade($carta['raridade'])) ?></span>
                <div class="forca"><?= (int) $carta['forca_geral'] ?></div>
                <div class="nome"><?= h($carta['nome']) ?></div>
                <div class="pos"><?= h($carta['posicao']) ?> — <?= h(nomePosicao($carta['posicao'])) ?></div>
            </div>
        <?php endforeach; ?>
    </div>

    <div class="linha-botoes">
        <button type="button" class="botao botao-cinza" id="revelar-tudo">Revelar todas</button>
        <a class="botao" href="colecao.php">Ver minha coleção</a>
        <a class="botao botao-cinza" href="loja.php">Voltar para a loja</a>
    </div>
</div>

<script src="js/abrir_pacote.js"></script>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

<?php
/* =====================================================================
   ABERTURA DO PACOTE - pos-condicao do RF7
   "saldo debitado e pacote é aberto revelando os jogadores ganhos".
   As cartas aparecem uma a uma, com uma animacao simples feita em
   JavaScript puro (js/abrir_pacote.js).

   O pacote so termina de ser aberto quando TODAS as cartas forem reveladas:
   ate la ele fica guardado na sessao e o protege.php traz o usuario de volta
   para ca se ele tentar ir para outra tela (inclusive pelo botao Voltar do
   navegador). Quando a ultima carta vira, o js/abrir_pacote.js avisa o
   servidor (POST "revelado") e os botoes para sair aparecem.
   (As cartas ja estao na colecao desde a compra -- isto e so a "abertura".)
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';

/* Todas as cartas reveladas: o pacote sai da sessao e o usuario fica livre
   para navegar. Chamado pelo js/abrir_pacote.js, sem recarregar a tela. */
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    if (validarCsrf() && ($_POST['acao'] ?? '') === 'revelado') {
        unset($_SESSION['pacote_aberto']);
    }
    http_response_code(204);
    exit;
}

// Os dados vem da compra feita em loja.php
if (empty($_SESSION['pacote_aberto'])) {
    irPara('loja.php');
}

$pacoteAberto = $_SESSION['pacote_aberto'];

$tituloPagina = 'Pacote aberto';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Pacote <?= h($pacoteAberto['nome_pacote']) ?></h1>
<p class="subtitulo">Clique nas cartas para revelar os jogadores que você ganhou.</p>

<div class="caixa">
    <div class="grade-cartas" id="cartas-pacote">
        <?php foreach ($pacoteAberto['cartas'] as $i => $carta): ?>
            <?php desenharCarta($carta, 'carta-virada', ['indice' => $i]); ?>
        <?php endforeach; ?>
    </div>

    <?php /* enquanto falta revelar: so o "Revelar todas"; depois, os botoes para sair */ ?>
    <div class="linha-botoes" id="botoes-revelar">
        <button type="button" class="botao" id="revelar-tudo">Revelar todas</button>
    </div>
    <p class="subtitulo" id="aviso-revelar" style="margin:12px 0 0">
        Revele todas as cartas para continuar.
    </p>
    <div class="linha-botoes" id="botoes-sair" hidden>
        <a class="botao" href="colecao.php">Ver minha coleção</a>
        <a class="botao botao-cinza" href="loja.php">Voltar para a loja</a>
    </div>
</div>

<?php /* formulario escondido: o JavaScript o envia quando a ultima carta vira */ ?>
<form id="form-revelado" method="post" action="abrir_pacote.php" hidden>
    <?php campoCsrf(); ?>
    <input type="hidden" name="acao" value="revelado">
</form>

<script src="js/abrir_pacote.js?v=3"></script>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

<?php
/* =====================================================================
   SELETOR DE TIMES (Modo Mundo) - usado na escolha do time e do adversario
   Mostra os times como quadrados com o escudo. Clicar em um quadrado abre,
   logo abaixo, o escudo, o nome, o pais e o elenco, com o botao de confirmar.
   Antes de dar require neste arquivo, defina:
       $times         -> lista de times (id_time_real, nome_time, escudo, pais_origem, tipo, nivel_forca)
       $elencos       -> jogadores de cada time, indexados pelo id do time
       $acaoForm      -> pagina que recebe o formulario (ex.: 'mundo_time.php')
   ===================================================================== */

/* Selecoes primeiro, depois os clubes; cada grupo so aparece se tiver time */
$grupos = [
    'Seleções' => array_filter($times, fn($t) => $t['tipo'] === 'Selecao'),
    'Clubes'   => array_filter($times, fn($t) => $t['tipo'] !== 'Selecao'),
];
?>
<form method="post" action="<?= h($acaoForm) ?>" id="form-time">
    <?php campoCsrf(); ?>
    <input type="hidden" name="id_time_real" id="id_time_real" value="">

    <?php foreach ($grupos as $titulo => $lista): ?>
        <?php if (!$lista) continue; ?>
        <h3 class="titulo-grupo-times"><?= h($titulo) ?></h3>
        <div class="grade-times">
            <?php foreach ($lista as $t): ?>
                <button type="button" class="tile-time" data-id="<?= (int) $t['id_time_real'] ?>"
                        title="<?= h($t['nome_time']) ?>" aria-pressed="false">
                    <img src="<?= h(caminhoEscudo($t['escudo'])) ?>" alt="" referrerpolicy="no-referrer"
                         onerror="this.style.visibility='hidden'">
                    <span><?= h($t['nome_time']) ?></span>
                </button>
            <?php endforeach; ?>
        </div>
    <?php endforeach; ?>

    <!-- Painel do time escolhido: escudo, nome, pais, elenco e botao de confirmar -->
    <div class="caixa" id="painel-time" hidden></div>
</form>

<script>
/* Dados que o PHP mandou para o JavaScript.
   json_encode transforma o array do PHP num objeto de JavaScript. */
const TIMES   = <?= json_encode(array_values($times), JSON_UNESCAPED_UNICODE) ?>;
const ELENCOS = <?= json_encode($elencos, JSON_UNESCAPED_UNICODE) ?>;
</script>
<script src="js/escolha_time.js?v=6"></script>

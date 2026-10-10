<?php
/* =====================================================================
   SELETOR DE TIMES (Modo Mundo) - usado na escolha do time e do adversario
   Mostra os times como quadrados com o escudo. Clicar em um quadrado abre,
   logo abaixo, um cartao com escudo, nome, estrelas, a forca de ataque,
   meio-campo e defesa do time e um campinho com a escalacao base.
   Antes de dar require neste arquivo, defina:
       $times          -> lista de times (id_time_real, nome_time, escudo, pais_origem, tipo, nivel_forca)
       $acaoForm       -> pagina que recebe o formulario (ex.: 'mundo_time.php')
       $meuTimeCartao  -> (opcional) o time do usuario. Quando existe (tela do
                          adversario), o cartao dele aparece ao lado do cartao
                          do time escolhido, e o botao Confirmar fica embaixo
                          dos dois. Sem ele, o botao fica dentro do cartao.
   ===================================================================== */

require_once __DIR__ . '/../simulacao/motor.php';   // forcaDoSetor()

/* "Gabriel Magalhaes" -> "G. Magalhaes" (so o primeiro nome vira inicial) */
function nomeCurtoDoJogador(string $nome): string
{
    $partes = preg_split('/\s+/u', trim($nome));
    if (count($partes) === 1) {
        return $partes[0];
    }
    return mb_substr($partes[0], 0, 1) . '. ' . end($partes);
}

/* Acrescenta ao time a forca de cada setor, as estrelas e a escalacao base.
   A forca sai do mesmo calculo do motor da partida: os 11 melhores do time
   no esquema padrao dele (coluna esquema_padrao), cada um com o desconto de
   quem joga fora de posicao. */
function acrescentarResumoDoTime(array $time): array
{
    $setores = [
        'ata' => ['PD', 'PE', 'ATA'],
        'mei' => ['VOL', 'MC', 'MAT'],
        'def' => ['GOL', 'LD', 'LE', 'ZAG'],
    ];

    $esquema   = $time['esquema_padrao'] ?? '4-3-3';
    if (!isset(ESQUEMAS[$esquema])) { $esquema = '4-3-3'; }
    $titulares = array_values(
        montarEscalacaoAutomatica(jogadoresDoTime((int) $time['id_time_real']), $esquema)
    );
    foreach ($setores as $chave => $posicoes) {
        $time[$chave] = (int) round(forcaDoSetor($titulares, $posicoes));
    }

    /* Estrelas (de meia em meia, de 0.5 a 5) pela media dos tres setores:
       70 = 2 estrelas, 75 = 3, 80 = 4, 85 ou mais = 5. */
    $media = ($time['ata'] + $time['mei'] + $time['def']) / 3;
    $time['estrelas'] = max(0.5, min(5.0, round((($media - 60) / 5) * 2) / 2));

    /* Escalacao base para o campinho do cartao. O campinho e deitado, com o
       gol na esquerda e o ataque na direita. As linhas do time (goleiro,
       defesa, volante, meio, ataque) viram colunas com o mesmo espaco entre
       elas -- girar as coordenadas do campo em pe juntava demais os nomes. */
    $ys = array_unique(array_map(fn($j) => $j['vaga']['y'], $titulares));
    rsort($ys);                                // da defesa (y alto) para o ataque
    $linhaDoY = [];
    $linha = -1;
    $anterior = null;
    foreach ($ys as $y) {                      // y parecidos formam a mesma linha
        if ($anterior === null || $anterior - $y > 8) { $linha++; }
        $linhaDoY[$y] = $linha;
        $anterior = $y;
    }
    $ultimaLinha = max(1, $linha);

    $time['esquema']   = $esquema;
    $time['titulares'] = array_map(fn($j) => [
        'n' => nomeCurtoDoJogador($j['nome']),
        'p' => $j['vaga']['pos'],
        'f' => forcaNaPosicao(
            (int) $j['forca_geral'], $j['posicao'], $j['vaga']['pos'], $j['posicoes_secundarias'] ?? []
        ),
        // goleiro a 8%; as demais linhas se repartem de 29% a 89%
        'x' => $linhaDoY[$j['vaga']['y']] === 0
                ? 8
                : round(29 + ($linhaDoY[$j['vaga']['y']] - 1) * (60 / max(1, $ultimaLinha - 1)), 1),
        'y' => $j['vaga']['x'],
    ], $titulares);

    return $time;
}

$times = array_map('acrescentarResumoDoTime', $times);

$modoConfronto = isset($meuTimeCartao);
if ($modoConfronto) {
    $meuTimeCartao = acrescentarResumoDoTime($meuTimeCartao);
}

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

    <?php if ($modoConfronto): ?>
        <!-- Seu time de um lado, o adversario escolhido do outro, e o botao embaixo -->
        <div class="confronto-cartoes">
            <div class="cartao-time" id="cartao-meu"></div>
            <div class="confronto-x" aria-hidden="true">×</div>
            <div class="cartao-time cartao-time-vazio" id="painel-time">
                <div class="cartao-time-etiqueta">Adversário</div>
                <div class="cartao-time-interrogacao" aria-hidden="true">?</div>
            </div>
        </div>
        <button type="submit" class="botao botao-largo botao-confronto" id="btn-confirmar" disabled>Confirmar</button>
    <?php else: ?>
        <!-- Cartao do time escolhido: escudo, nome, estrelas, ATA / MEI / DEF, campinho e confirmar -->
        <div class="cartao-time" id="painel-time" hidden></div>
    <?php endif; ?>
</form>

<script>
/* Dados que o PHP mandou para o JavaScript.
   json_encode transforma o array do PHP num objeto de JavaScript. */
const TIMES    = <?= json_encode(array_values($times), JSON_UNESCAPED_UNICODE) ?>;
const MEU_TIME = <?= $modoConfronto ? json_encode($meuTimeCartao, JSON_UNESCAPED_UNICODE) : 'null' ?>;
</script>
<script src="js/escolha_time.js?v=11"></script>

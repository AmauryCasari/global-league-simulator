<?php
/* =====================================================================
   DESENHO DO CAMPO DE FUTEBOL (versao parada, so para olhar)
   Usado na tela das formacoes (Figura 20), que mostra os dois times lado
   a lado. O campo em si e feito so com CSS; aqui posicionamos os 11
   jogadores em cima dele. O campo CLICAVEL das telas de escalacao
   (Figuras 19 e 26 a 28) e desenhado em JavaScript (js/gerenciar_time.js).
   Aqui ficam tambem as contas de cor usadas nas telas de partida.
   ===================================================================== */

/**
 * Desenha o campo com os jogadores.
 *
 * @param string $esquema    ex: "4-4-2"
 * @param array  $escalacao  array indexado pela vaga (0 a 10) com os dados
 *                           do jogador. Vagas sem jogador ficam vazias.
 * @param string $cor        cor das camisas (hexadecimal)
 */
function desenharCampo(string $esquema, array $escalacao, string $cor = '#c9962f'): void
{
    $vagas = ESQUEMAS[$esquema]['vagas'] ?? ESQUEMAS['4-4-2']['vagas'];
    ?>
    <div class="campo">
        <div class="area-gol baixo"></div>
        <div class="area-gol cima"></div>

        <?php foreach ($vagas as $indice => $vaga):
            $jogador = $escalacao[$indice] ?? null;
            $vazia   = ($jogador === null);

            /* Na camisa aparece o over que ele TEM NAQUELA VAGA: quem esta
               fora de posicao mostra o valor ja descontado e ganha uma
               marca visual. */
            $forcaNaVaga = 0;
            $perda       = 0;
            if (!$vazia) {
                $forcaNaVaga = forcaNaPosicao(
                    (int) $jogador['forca_geral'], $jogador['posicao'], $vaga['pos'],
                    $jogador['posicoes_secundarias'] ?? []
                );
                $perda = (int) $jogador['forca_geral'] - $forcaNaVaga;
            }
        ?>
            <div
                class="jogador-campo<?= $vazia ? ' vazio' : '' ?><?= $perda > 0 ? ' fora-posicao' : '' ?>"
                <?php if ($perda > 0): ?>
                    title="<?= h($jogador['nome'] . ' é ' . nomePosicao($jogador['posicao'])
                              . ' jogando de ' . nomePosicao($vaga['pos']) . ': -' . $perda . ' de over') ?>"
                <?php endif; ?>
                style="left:<?= (float) $vaga['x'] ?>%; top:<?= (float) $vaga['y'] ?>%"
            >
                <span class="camisa" <?= $vazia ? '' : 'style="background:' . h($cor) . ';color:' . corDoNumeroNaCamisa($cor) . '"' ?>>
                    <?= $vazia ? '&ndash;' : (int) $forcaNaVaga ?>
                </span>
                <span class="rotulo">
                    <?= $vazia ? 'Vaga livre' : h(nomeCurtoDoJogador($jogador['nome'])) ?>
                </span>
                <span class="rotulo rotulo-pos">
                    <?= h($vaga['pos']) ?>
                </span>
            </div>
        <?php endforeach; ?>
    </div>
    <?php
}

/**
 * Cor do numero dentro da camisa: escura quando a cor do time e clara
 * (ex.: branco, amarelo) e branca quando e escura (ex.: azul, vinho).
 * Usa a luminancia relativa da cor (a mesma conta do contraste de acessibilidade).
 */
function corDoNumeroNaCamisa(string $cor): string
{
    $hex = ltrim($cor, '#');
    if (!preg_match('/^[0-9a-f]{6}$/i', $hex)) {
        return '#17120a';
    }

    $luminancia = luminanciaDeRgb(array_map('hexdec', str_split($hex, 2)));

    return $luminancia > 0.18 ? '#17120a' : '#ffffff';
}

/**
 * Luminancia relativa (0 = preto, 1 = branco) de uma cor [r, g, b] de 0 a 255.
 */
function luminanciaDeRgb(array $rgb): float
{
    $canais = array_map(function ($valor) {
        $c = $valor / 255;
        return $c <= 0.03928 ? $c / 12.92 : pow(($c + 0.055) / 1.055, 2.4);
    }, $rgb);

    return 0.2126 * $canais[0] + 0.7152 * $canais[1] + 0.0722 * $canais[2];
}

/**
 * Cor do time para usar em TEXTO e detalhes sobre o fundo escuro do site:
 * se for escura demais para ler (ex.: azul-marinho), vai clareando aos
 * poucos, misturando com branco, ate o contraste ficar bom (minimo 3, o que
 * a WCAG pede para detalhes e titulos grandes; com 4,5 o azul-marinho virava
 * um azul acinzentado e claro).
 */
function corLegivelNoFundoEscuro(string $cor): string
{
    $hex = ltrim($cor, '#');
    if (!preg_match('/^[0-9a-f]{6}$/i', $hex)) {
        return '#e0b354';
    }

    $rgb = array_map('hexdec', str_split($hex, 2));
    $luminanciaDoFundo = 0.009;                      // o cinza quase preto das caixas (#161815)

    for ($passo = 0; $passo < 15; $passo++) {
        if ((luminanciaDeRgb($rgb) + 0.05) / ($luminanciaDoFundo + 0.05) >= 3.0) {
            break;
        }
        $rgb = array_map(fn($c) => (int) round($c + (255 - $c) * 0.12), $rgb);
    }

    return sprintf('#%02x%02x%02x', $rgb[0], $rgb[1], $rgb[2]);
}

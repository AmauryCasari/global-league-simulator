<?php
/* =====================================================================
   DESENHO DO CAMPO DE FUTEBOL
   Usado na tela de escalacao (Figura 19) e na tela de gerenciamento do
   time (Figuras 26 a 28). O campo em si e feito so com CSS; aqui
   posicionamos os 11 jogadores em cima dele.
   ===================================================================== */

/**
 * Desenha o campo com os jogadores.
 *
 * @param string $esquema    ex: "4-4-2"
 * @param array  $escalacao  array indexado pela vaga (0 a 10) com os dados
 *                           do jogador. Vagas sem jogador ficam vazias.
 * @param bool   $clicavel   se true, cada posicao vira um botao que abre o
 *                           painel lateral (usado no "Gerenciar Time").
 * @param string $cor        cor das camisas (hexadecimal)
 */
function desenharCampo(string $esquema, array $escalacao, bool $clicavel = false, string $cor = '#c9962f'): void
{
    $vagas = ESQUEMAS[$esquema]['vagas'] ?? ESQUEMAS['4-4-2']['vagas'];
    ?>
    <div class="campo">
        <div class="area-gol baixo"></div>
        <div class="area-gol cima"></div>

        <?php foreach ($vagas as $indice => $vaga):
            $jogador = $escalacao[$indice] ?? null;
            $numero  = $indice + 1;          // numero da camisa = ordem da vaga
            $vazia   = ($jogador === null);
            $etiqueta = $clicavel ? 'button' : 'div';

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
            <<?= $etiqueta ?>
                <?= $clicavel ? 'type="button"' : '' ?>
                class="jogador-campo<?= $vazia ? ' vazio' : '' ?><?= $perda > 0 ? ' fora-posicao' : '' ?>"
                <?php if ($perda > 0): ?>
                    title="<?= h($jogador['nome'] . ' é ' . nomePosicao($jogador['posicao'])
                              . ' jogando de ' . nomePosicao($vaga['pos']) . ': -' . $perda . ' de over') ?>"
                <?php endif; ?>
                style="left:<?= (float) $vaga['x'] ?>%; top:<?= (float) $vaga['y'] ?>%"
                <?php if ($clicavel): ?>
                    data-vaga="<?= (int) $indice ?>"
                    data-posicao="<?= h($vaga['pos']) ?>"
                <?php endif; ?>
            >
                <span class="camisa" <?= $vazia ? '' : 'style="background:' . h($cor) . '"' ?>>
                    <?= $vazia ? '+' : (int) $forcaNaVaga ?>
                </span>
                <span class="rotulo">
                    <?= $vazia ? 'Escolher' : h(primeiroNomeCurto($jogador['nome'])) ?>
                </span>
                <span class="rotulo rotulo-pos">
                    <?= (int) $numero ?> &middot; <?= h($vaga['pos']) ?>
                </span>
            </<?= $etiqueta ?>>
        <?php endforeach; ?>
    </div>
    <?php
}

/**
 * Encurta o nome do jogador para caber embaixo da camisa.
 * Ex: "Gabriel Paulista" -> "G. Paulista"
 */
function primeiroNomeCurto(string $nome): string
{
    $partes = preg_split('/\s+/', trim($nome));
    if (count($partes) === 1) {
        return $partes[0];
    }
    return mb_substr($partes[0], 0, 1) . '. ' . end($partes);
}

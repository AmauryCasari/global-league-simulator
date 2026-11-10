<?php
/* =====================================================================
   TELA DAS FORMACOES DOS TIMES (Figura 20)
   Comparacao lado a lado dos dois times antes do apito inicial,
   com o botao "Simular" que chama o motor de simulacao (RF5).
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';
require_once __DIR__ . '/php/includes/campo.php';
require_once __DIR__ . '/php/simulacao/preparar_partida.php';

$haviaAdversario = !empty($_SESSION['adversario_escolhido']);
$partida = prepararTimesDaPartida();

if ($partida === null) {

    $modo = $_SESSION['modo_jogo'] ?? '';

    /* Caso mais comum: o usuario apertou "voltar" DEPOIS que a partida ja
       foi simulada (a simulacao limpa o adversario da sessao). Isso nao e
       erro dele, entao nao faz sentido mostrar "escalacao incompleta" --
       so avisamos que aquela partida acabou e levamos para onde da para
       comecar outra, sem precisar refazer tudo. */
    if (empty($_SESSION['adversario_escolhido'])) {
        /* Se havia um adversario e a preparacao o descartou, e porque ele era
           do outro modo de jogo (ver prepararTimesDaPartida). */
        definirAvisoTexto($haviaAdversario
            ? 'Você trocou de modo de jogo. Escolha o adversário de novo.'
            : 'Essa partida já foi simulada. Escolha um adversário para jogar de novo.', 'erro');
        irPara($modo === 'Meu Time'
            ? 'meu_time.php'
            : (!empty($_SESSION['time_escolhido']) ? 'mundo_adversario.php' : 'mundo_time.php'));
    }

    // Aqui sim e escalacao incompleta de verdade
    definirAviso('Msg3', 'erro');       // "Escalação incompleta ou parâmetros ausentes"
    irPara($modo === 'Meu Time' ? 'gerenciar_time.php' : 'mundo_time.php');
}

$mandante  = $partida['mandante'];
$visitante = $partida['visitante'];

$tituloPagina  = 'Formações';
$jogoCampeonato = $partida['tipo'] === 'Campeonato' ? ($_SESSION['jogo_campeonato'] ?? null) : null;
$mostrarVoltar = $jogoCampeonato ? 'campeonato.php'
               : ($partida['modo'] === 'Meu Time' ? 'meu_time.php' : 'escalacao.php');
require __DIR__ . '/php/includes/cabecalho.php';

/** Mostra a coluna de um time (escudo, nome, tatica, campo e titulares). */
function colunaDoTime(array $time): void
{
    $destaque = corLegivelNoFundoEscuro($time['cor']);   // cor do time, legivel no fundo escuro
    ?>
    <div class="lado-time" style="--destaque: <?= h($destaque) ?>">
        <img src="<?= h(caminhoEscudo($time['escudo'])) ?>" alt="Escudo"
             style="width:56px;height:56px;object-fit:contain"
             referrerpolicy="no-referrer" onerror="this.style.display='none'">

        <div class="nome-grande"><?= h($time['nome']) ?></div>
        <div class="subtitulo" style="margin:0">
            Esquema <?= h($time['esquema']) ?>, estilo <?= h($time['estilo']) ?>
        </div>
        <div style="color:var(--destaque);font-weight:700;font-size:14px;margin:6px 0 12px">
            Força média: <?= mediaForca($time['titulares']) ?>
        </div>

        <?php
        // Reindexa os titulares na ordem das vagas do esquema para desenhar o campo
        desenharCampo($time['esquema'], array_values($time['titulares']), $time['cor']);
        ?>

        <ul class="lista-titulares">
            <?php foreach (array_values($time['titulares']) as $i => $jogador): ?>
                <li>
                    <span>
                        <span class="lp">
                            <?= h($jogador['vaga']['pos'] ?? $jogador['posicao']) ?>
                        </span>
                        <span class="nome-jogador"><?= h($jogador['nome']) ?></span>
                    </span>
                    <span><?= htmlForcaTitular($jogador) ?></span>
                </li>
            <?php endforeach; ?>
        </ul>
    </div>
    <?php
}
?>

<h1>Formações</h1>
<p class="subtitulo">
    <?php if ($partida['tipo'] === 'Amistoso'): ?>
        Partida amistosa: este jogo não dá moedas.
    <?php elseif ($jogoCampeonato): ?>
        Rodada <?= (int) $jogoCampeonato['rodada'] ?> de <?= (int) $jogoCampeonato['total_rodadas'] ?> do campeonato:
        a partida vale pontos na tabela e moedas conforme o resultado.
    <?php else: ?>
        Partida competitiva: você ganha moedas conforme o resultado.
    <?php endif; ?>
</p>

<?php foreach ($partida['suspensoes'] ?? [] as $troca): ?>
    <div class="aviso-fixo">
        <strong><?= h($troca['saiu']) ?></strong> está suspenso: foi expulso na última partida e cumpre 1 jogo.
        <strong><?= h($troca['entrou']) ?></strong> entra no lugar dele.
    </div>
<?php endforeach; ?>

<div class="caixa">
    <div class="confronto">
        <?php colunaDoTime($mandante); ?>
        <div class="versus">X</div>
        <?php colunaDoTime($visitante); ?>
    </div>
</div>

<?php if ($partida['modo'] === 'Meu Time'): ?>
    <!-- Meu Time: da para mexer na escalacao/tatica antes de jogar; depois de
         salvar, o Gerenciar time volta para esta tela -->
    <a class="botao botao-cinza botao-largo" href="gerenciar_time.php?partida=1"
       style="margin-bottom:10px">Gerenciar time</a>
<?php endif; ?>

<form method="post" action="partida.php">
    <?php campoCsrf(); ?>
    <button type="submit" class="botao botao-largo" style="font-size:18px;padding:16px">
        Simular partida
    </button>
</form>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

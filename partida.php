<?php
/* =====================================================================
   TELA DA PARTIDA (Figura 21) - RF5 Realizar Simulacao
   Mostra o placar final, a posse de bola e a lista de eventos
   (gols e cartoes com o minuto), alem do botao "Encerrar Jogo".
   Partida de campeonato (RF15): tambem grava a rodada e mostra o atalho
   para a tabela de classificacao.
   Msg5: "Simulação concluída com sucesso" / "Falha ao processar a simulação"

   COMO FUNCIONA:
   - Ao receber o POST vindo da tela de formacoes, o sistema simula,
     salva no banco e REDIRECIONA para partida.php?id=N.
   - Assim, se o usuario apertar F5, a pagina apenas mostra de novo o
     resultado ja salvo, sem simular outra partida nem creditar moedas
     duas vezes (RNF03).
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';
require_once __DIR__ . '/php/simulacao/motor.php';
require_once __DIR__ . '/php/simulacao/preparar_partida.php';
require_once __DIR__ . '/php/includes/campeonato.php';
require_once __DIR__ . '/php/includes/campo.php';      // corLegivelNoFundoEscuro() e corDoNumeroNaCamisa()

/* =================== 1) SIMULAR (recebe o POST) ====================== */
if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    if (!validarCsrf()) {
        /* Volta para onde o usuario estava, e nao para o menu: cair no menu
           faz parecer que o botao simplesmente nao funcionou. */
        definirAvisoTexto('Sessão expirada. Tente simular a partida de novo.', 'erro');
        irPara(($_SESSION['modo_jogo'] ?? '') === 'Meu Time' ? 'meu_time.php' : 'modo.php');
    }

    $partida = prepararTimesDaPartida();

    if ($partida === null) {
        /* Sem partida para simular (ex.: o formulario foi enviado de novo depois
           de a partida ja ter sido simulada): volta para o painel do modo. */
        definirAviso('Msg5', 'erro');       // "Falha ao processar a simulação"
        irPara(($_SESSION['modo_jogo'] ?? '') === 'Meu Time' ? 'meu_time.php' : 'modo.php');
    }

    /* Partida de campeonato: o jogo da rodada foi guardado na sessao pela
       tela do campeonato. Confere se ele e mesmo contra este adversario. */
    $jogoCampeonato = null;
    if ($partida['modo'] === 'Meu Time' && $partida['tipo'] === 'Campeonato') {
        $jogoCampeonato = $_SESSION['jogo_campeonato'] ?? null;
        if (!$jogoCampeonato
            || (int) $jogoCampeonato['id_visitante'] !== (int) ($_SESSION['adversario_escolhido'] ?? 0)) {
            definirAviso('Msg5', 'erro');
            irPara('campeonato.php');
        }
    }

    try {
        // ---- Chama o motor de simulacao
        $resultado = simularPartida($partida['mandante'], $partida['visitante']);

        // ---- Salva no banco (e credita moedas quando for Meu Time competitivo)
        $salvo = salvarSimulacao(
            idUsuario(),
            $partida['modo'],
            $partida['tipo'],
            $partida['mandante']['nome'],
            $partida['mandante']['escudo'],
            $partida['visitante']['nome'],
            $partida['visitante']['escudo'],
            $resultado,
            $jogoCampeonato
        );
    } catch (Throwable $e) {
        error_log('Falha na simulacao: ' . $e->getMessage());
        definirAviso('Msg5', 'erro');
        irPara($jogoCampeonato !== null ? 'campeonato.php' : 'modo.php');
    }

    // Limpa o adversario para a proxima partida ser sorteada/escolhida de novo
    unset($_SESSION['adversario_escolhido'], $_SESSION['tatica_adversario'], $_SESSION['jogo_campeonato']);

    definirAviso('Msg5', 'ok');             // "Simulação concluída com sucesso"
    irPara('partida.php?id=' . $salvo['id_partida']);
}

/* =================== 2) MOSTRAR O RESULTADO ========================== */
$idPartida = (int) ($_GET['id'] ?? 0);

// Busca a partida SO se ela for do usuario logado (RNF01)
$busca = conectar()->prepare(
    'SELECT * FROM simulacoes_partidas WHERE id_partida = ? AND id_usuario = ?'
);
$busca->execute([$idPartida, idUsuario()]);
$partidaSalva = $busca->fetch();

if (!$partidaSalva) {
    /* Sem id valido nao ha o que mostrar (acontece ao abrir partida.php na
       mao, ou ao voltar para uma partida de outro usuario). Mandar para o
       menu com "falha na simulacao" assusta e nao ajuda: nada falhou, a
       partida so nao existe. O historico e o lugar util aqui. */
    definirAvisoTexto('Partida não encontrada. Aqui estão as suas partidas.', 'erro');
    irPara('historico.php');
}

$eventos      = json_decode($partidaSalva['eventos_partida'], true) ?: [];
$estatisticas = json_decode($partidaSalva['estatisticas'], true) ?: [];

$golsMandante  = (int) $partidaSalva['placar_mandante'];
$golsVisitante = (int) $partidaSalva['placar_visitante'];

// Resultado do ponto de vista do usuario (ele sempre e o mandante)
if     ($golsMandante >  $golsVisitante) { $texto = 'VITÓRIA!'; $classe = 'resultado-vitoria'; }
elseif ($golsMandante === $golsVisitante) { $texto = 'EMPATE';  $classe = 'resultado-empate'; }
else                                      { $texto = 'DERROTA'; $classe = 'resultado-derrota'; }

/* Cor de cada time. A partida salva so guarda nome e escudo, entao a cor vem
   do cadastro do time: o clube do proprio usuario (Meu Time) ou o time real
   do Modo Mundo, procurado pelo nome. */
function corDoTimePeloNome(string $nome, string $padrao): string
{
    $busca = conectar()->prepare('SELECT cor_principal FROM times_reais WHERE nome_time = ? LIMIT 1');
    $busca->execute([$nome]);
    $cor = $busca->fetchColumn();
    return $cor ?: $padrao;
}

$clubeDoUsuario = timeDoUsuario(idUsuario());
$corMandante = ($clubeDoUsuario && $clubeDoUsuario['nome_time'] === $partidaSalva['time_mandante'])
    ? $clubeDoUsuario['cor_principal']
    : corDoTimePeloNome($partidaSalva['time_mandante'], '#C9962F');
$corVisitante = corDoTimePeloNome($partidaSalva['time_visitante'], '#8D9287');

/* Dois times de cores quase iguais (ex.: Corinthians x Santos, os dois
   brancos) nao dariam para distinguir nas barras: o visitante vira cinza. */
function coresParecidas(string $a, string $b): bool
{
    $rgb = fn($hex) => array_map('hexdec', str_split(ltrim($hex, '#'), 2));
    [$r1, $g1, $b1] = $rgb($a);
    [$r2, $g2, $b2] = $rgb($b);
    return sqrt(($r1 - $r2) ** 2 + ($g1 - $g2) ** 2 + ($b1 - $b2) ** 2) < 70;
}
if (coresParecidas($corMandante, $corVisitante)) {
    $corVisitante = '#8D9287';
}

// Cores usadas nas barras: a do time, clareada se for escura demais para o fundo escuro
$barraMandante  = corLegivelNoFundoEscuro($corMandante);
$barraVisitante = corLegivelNoFundoEscuro($corVisitante);

$posseM = (int) ($estatisticas['posse_mandante'] ?? 50);
$posseV = (int) ($estatisticas['posse_visitante'] ?? 50);

/* Partida de campeonato: rodada, situacao do campeonato e atalho para a tabela */
$campeonatoDaPartida = $partidaSalva['tipo_partida'] === 'Campeonato'
    ? campeonatoDaPartida((int) $partidaSalva['id_partida'])
    : null;

/* Botoes do fim da partida, um conjunto para cada modo:
     - Campeonato: a tabela (de onde sai a proxima rodada) e voltar ao Meu Time;
     - Meu Time:   "Jogar contra outro adversario" ja sorteia o proximo (nunca o
                   mesmo desta partida), sem passar pelo painel, e voltar ao Meu Time;
     - Mundo:      outro adversario para o mesmo time, trocar de time ou
                   "Encerrar Jogo" (Figura 21), que volta para o menu. */
$ehMeuTime = $partidaSalva['modo_jogo'] === 'Meu Time';

$tituloPagina = 'Partida';
require __DIR__ . '/php/includes/cabecalho.php';

/** Icone de cada tipo de evento. */
function iconeEvento(string $tipo): string
{
    return match ($tipo) {
        'gol'      => '<span class="icone-ev"><img class="ev-gol" src="img/evento_gol.webp" alt="Gol"></span>',
        'amarelo'  => '<span class="icone-ev"><img class="ev-cartao" src="img/evento_amarelo.webp" alt="Cartão amarelo"></span>',
        'vermelho' => '<span class="icone-ev"><img class="ev-cartao" src="img/evento_vermelho.webp" alt="Cartão vermelho"></span>',
        default    => '<span class="icone-ev">&bull;</span>',
    };
}

/** Texto de cada tipo de evento. */
function textoEvento(array $evento): string
{
    return match ($evento['tipo']) {
        'gol'      => 'Gol de ' . $evento['jogador'],
        'amarelo'  => 'Cartão amarelo para ' . $evento['jogador'],
        'vermelho' => 'Cartão vermelho para ' . $evento['jogador']
                      . (($evento['motivo'] ?? '') === 'segundo amarelo' ? ' (2º amarelo)' : ''),
        default    => $evento['jogador'],
    };
}

/** Gols esperados com virgula decimal ("1,35"), ou um traco se a partida nao guardou o numero. */
function golsEsperados($valor): string
{
    return is_numeric($valor) ? number_format((float) $valor, 2, ',', '') : '-';
}

/** Uma linha de estatistica com os dois valores lado a lado. */
function linhaEstatistica(string $rotulo, $valorM, $valorV, string $corM, string $corV): void
{
    ?>
    <div class="linha-stat">
        <div class="rotulo-stat"><?= h($rotulo) ?></div>
        <strong style="text-align:center"><?= h((string) $valorM) ?></strong>
        <div style="height:6px;background:var(--fundo-caixa2);border-radius:3px;overflow:hidden;display:flex">
            <?php
            $total = max(1, (int) $valorM + (int) $valorV);
            $pct   = (int) round((int) $valorM / $total * 100);
            ?>
            <span style="width:<?= $pct ?>%;background:<?= h($corM) ?>"></span>
            <span style="width:<?= 100 - $pct ?>%;background:<?= h($corV) ?>"></span>
        </div>
        <strong style="text-align:center"><?= h((string) $valorV) ?></strong>
    </div>
    <?php
}
?>

<?php
/* Que partida foi esta, numa frase: "Rodada 3 de 7 do campeonato, em
   21/10/2026 às 20:14." -- em vez de varias informacoes soltas em fila. */
if ($campeonatoDaPartida) {
    $descricaoPartida = 'Rodada ' . (int) $campeonatoDaPartida['rodada'] . ' de '
                      . (int) $campeonatoDaPartida['total_rodadas'] . ' do campeonato';
} elseif ($partidaSalva['tipo_partida'] === 'Amistoso') {
    $descricaoPartida = 'Amistoso do ' . ($partidaSalva['modo_jogo'] === 'Mundo' ? 'Modo Mundo' : $partidaSalva['modo_jogo']);
} else {
    $descricaoPartida = 'Partida ' . mb_strtolower($partidaSalva['tipo_partida']) . ' do ' . $partidaSalva['modo_jogo'];
}
$quandoFoi = strtotime($partidaSalva['data_hora']);
?>

<h1>Resultado da partida</h1>
<p class="subtitulo">
    <?= h($descricaoPartida) ?>, em <?= h(date('d/m/Y', $quandoFoi)) ?> às <?= h(date('H:i', $quandoFoi)) ?>.
</p>

<!-- ---------- Placar ---------- -->
<div class="placar">
    <div>
        <img src="<?= h(caminhoEscudo($partidaSalva['escudo_mandante'])) ?>" alt="Escudo" class="placar-escudo" width="48" height="48" referrerpolicy="no-referrer"
             onerror="this.style.visibility='hidden'">
        <div class="time-nome"><?= h($partidaSalva['time_mandante']) ?></div>
        <div class="numero"><?= $golsMandante ?></div>
    </div>
    <div class="traco">×</div>
    <div>
        <img src="<?= h(caminhoEscudo($partidaSalva['escudo_visitante'])) ?>" alt="Escudo" class="placar-escudo" width="48" height="48" referrerpolicy="no-referrer"
             onerror="this.style.visibility='hidden'">
        <div class="time-nome"><?= h($partidaSalva['time_visitante']) ?></div>
        <div class="numero"><?= $golsVisitante ?></div>
    </div>
</div>

<div class="resultado-texto <?= $classe ?>"><?= $texto ?></div>

<?php /* aviso-fixo: fazem parte do resultado e ficam na tela (a classe .aviso some sozinha) */ ?>
<?php if ((int) $partidaSalva['moedas_ganhas'] > 0): ?>
    <div class="aviso-fixo aviso-fixo-ok">
        Você ganhou <strong><?= (int) $partidaSalva['moedas_ganhas'] ?> moedas</strong> nesta partida!
    </div>
<?php elseif ($partidaSalva['tipo_partida'] === 'Amistoso'): ?>
    <div class="aviso-fixo aviso-fixo-info">
        Partida amistosa: amistosos não dão moedas virtuais.
    </div>
<?php endif; ?>

<?php if ($campeonatoDaPartida && $campeonatoDaPartida['situacao'] === 'Finalizado'
          && (int) $campeonatoDaPartida['rodada'] === (int) $campeonatoDaPartida['total_rodadas']): ?>
    <div class="faixa-campeonato">
        Fim do campeonato:
        <?php if ((int) $campeonatoDaPartida['posicao_final'] === 1): ?>
            <strong>seu time é o campeão!</strong>
        <?php else: ?>
            seu time terminou em <strong><?= (int) $campeonatoDaPartida['posicao_final'] ?>º lugar</strong>.
        <?php endif; ?>
        <?php if ((int) $campeonatoDaPartida['premio_moedas'] > 0): ?>
            Prêmio: <strong><?= (int) $campeonatoDaPartida['premio_moedas'] ?> moedas</strong>.
        <?php endif; ?>
    </div>
<?php endif; ?>

<!-- ---------- Estatisticas ---------- -->
<div class="caixa">
    <h2>Estatísticas</h2>

    <div style="text-align:center;color:var(--texto-fraco);font-size:13px">Posse de bola</div>
    <div class="barra-posse">
        <span class="p1" style="width:<?= $posseM ?>%;background:<?= h($barraMandante) ?>;color:<?= corDoNumeroNaCamisa($barraMandante) ?>"><?= $posseM ?>%</span>
        <span class="p2" style="width:<?= $posseV ?>%;background:<?= h($barraVisitante) ?>;color:<?= corDoNumeroNaCamisa($barraVisitante) ?>"><?= $posseV ?>%</span>
    </div>

    <?php
    linhaEstatistica('Finalizações',
        $estatisticas['finalizacoes_mandante']  ?? 0, $estatisticas['finalizacoes_visitante']  ?? 0,
        $barraMandante, $barraVisitante);
    linhaEstatistica('Chutes a gol',
        $estatisticas['chutes_gol_mandante']    ?? 0, $estatisticas['chutes_gol_visitante']    ?? 0,
        $barraMandante, $barraVisitante);
    linhaEstatistica('Escanteios',
        $estatisticas['escanteios_mandante']    ?? 0, $estatisticas['escanteios_visitante']    ?? 0,
        $barraMandante, $barraVisitante);
    linhaEstatistica('Faltas',
        $estatisticas['faltas_mandante']        ?? 0, $estatisticas['faltas_visitante']        ?? 0,
        $barraMandante, $barraVisitante);
    ?>

    <p class="subtitulo" style="margin:16px 0 0;font-size:12px">
        Gols esperados:
        <?= h(golsEsperados($estatisticas['gols_esperados_mandante'] ?? null)) ?>
        ×
        <?= h(golsEsperados($estatisticas['gols_esperados_visitante'] ?? null)) ?>
    </p>
</div>

<!-- ---------- Eventos ---------- -->
<div class="caixa">
    <h2>Eventos da partida</h2>

    <?php if (empty($eventos)): ?>
        <p class="subtitulo">Partida sem gols e sem cartões.</p>
    <?php else: ?>
        <ul class="eventos">
            <?php foreach ($eventos as $evento): ?>
                <li>
                    <span class="minuto"><?= (int) $evento['minuto'] ?>'</span>
                    <?= iconeEvento($evento['tipo']) ?>
                    <span><?= h(textoEvento($evento)) ?></span>
                    <span class="quem-time"><?= h($evento['nome_time']) ?></span>
                </li>
            <?php endforeach; ?>
        </ul>
    <?php endif; ?>
</div>

<div class="linha-botoes">
    <?php if ($campeonatoDaPartida): ?>
        <a class="botao" href="campeonato.php">Ver tabela do campeonato</a>
        <a class="botao botao-cinza" href="meu_time.php">Voltar para o menu</a>
    <?php elseif ($ehMeuTime): ?>
        <form method="post" action="jogar_partida.php" style="display:contents">
            <?php campoCsrf(); ?>
            <button type="submit" class="botao">Jogar contra outro adversário</button>
        </form>
        <a class="botao botao-cinza" href="meu_time.php">Voltar para o menu</a>
    <?php else: ?>
        <?php if (!empty($_SESSION['time_escolhido'])): ?>
            <a class="botao" href="mundo_adversario.php">Outro adversário</a>
            <a class="botao botao-cinza" href="mundo_time.php">Trocar de time</a>
        <?php else: /* partida antiga aberta pelo historico: sem time escolhido na sessao */ ?>
            <a class="botao" href="mundo_time.php">Jogar outro amistoso</a>
        <?php endif; ?>
        <a class="botao botao-cinza" href="menu.php">Encerrar Jogo</a>
    <?php endif; ?>
</div>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

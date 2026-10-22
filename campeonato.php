<?php
/* =====================================================================
   CAMPEONATO - MODO MEU TIME - RF15
   O clube do usuario disputa um campeonato de pontos corridos contra 7
   clubes do Modo Mundo (todos contra todos, 7 rodadas). A tela mostra a
   tabela de classificacao, o proximo jogo e os resultados da ultima
   rodada. As regras ficam em php/includes/campeonato.php.
   Pre-condicao: clube criado (RF13) e escalacao completa (RF3).
   Msg15: "Campeonato iniciado com sucesso"
        / "Não foi possível iniciar o campeonato"
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';
require_once __DIR__ . '/php/includes/campeonato.php';

$_SESSION['modo_jogo'] = 'Meu Time';

$idUsuario = idUsuario();
$clube     = timeDoUsuario($idUsuario);
if (!$clube) {
    definirAviso('Msg13', 'erro');
    irPara('criar_time.php');
}

$escalacao   = carregarEscalacao($idUsuario, 'Meu Time');
$escalacaoOk = $escalacao && count($escalacao['titulares']) >= 11;

/* =================== ACOES (POST) =================================== */
if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    if (!validarCsrf()) {
        definirAvisoTexto('Sessão expirada. Tente de novo.', 'erro');
        irPara('campeonato.php');
    }

    if (!$escalacaoOk) {
        definirAviso('Msg3', 'erro');           // "Escalação incompleta ou parâmetros ausentes"
        irPara('gerenciar_time.php');
    }

    $acao = $_POST['acao'] ?? '';

    /* ---- Comecar um campeonato novo ---------------------------------- */
    if ($acao === 'iniciar' && !campeonatoEmAndamento($idUsuario)) {
        /* Os rivais sao escolhidos pela forca real do time que vai a campo:
           a media dos 11 titulares, ja com o desconto de quem esta fora de
           posicao (o mesmo criterio do sorteio de adversario do RF14). */
        $forca = mediaForca(anexarVagas($escalacao['titulares'], $escalacao['esquema_tatico']));
        try {
            iniciarCampeonato($idUsuario, $forca);
            definirAviso('Msg15', 'ok');
        } catch (Throwable $e) {
            error_log('Falha ao iniciar campeonato: ' . $e->getMessage());
            definirAviso('Msg15', 'erro');
        }
        irPara('campeonato.php');
    }

    /* ---- Jogar a rodada: segue para as telas de sempre ----------------
       Guarda na sessao o adversario e o jogo do campeonato. A tela de
       formacoes mostra os dois times e a tela da partida simula e grava a
       rodada (salvarSimulacao -> registrarRodadaDoCampeonato). */
    if ($acao === 'jogar') {
        $campeonato = campeonatoEmAndamento($idUsuario);
        $jogo = $campeonato
            ? jogoDoUsuario((int) $campeonato['id_campeonato'], (int) $campeonato['rodada_atual'])
            : null;

        if (!$jogo || $jogo['gols_mandante'] !== null) {
            definirAviso('Msg14', 'erro');      // "Erro ao escolher adversário para o seu time"
            irPara('campeonato.php');
        }

        $_SESSION['adversario_escolhido'] = (int) $jogo['id_visitante'];
        $_SESSION['tipo_partida']         = 'Campeonato';
        $_SESSION['jogo_campeonato']      = [
            'id_campeonato' => (int) $campeonato['id_campeonato'],
            'id_jogo'       => (int) $jogo['id_jogo'],
            'rodada'        => (int) $campeonato['rodada_atual'],
            'total_rodadas' => (int) $campeonato['total_rodadas'],
            'id_visitante'  => (int) $jogo['id_visitante'],
        ];
        unset($_SESSION['tatica_adversario']);  // tatica do adversario e escolhida de novo

        definirAviso('Msg14', 'ok');            // "Partida encontrada com sucesso"
        irPara('formacoes.php');
    }

    irPara('campeonato.php');
}

/* =================== DADOS DA TELA ================================== */
$emAndamento = campeonatoEmAndamento($idUsuario);
$finalizados = campeonatosFinalizados($idUsuario);

/* Sem campeonato em andamento, a tela mostra como terminou o ultimo
   (classificacao final), ate o usuario comecar outro. */
$mostrado = $emAndamento ?: ($finalizados[0] ?? null);

$tabela = [];
$proximoJogo = null;
$ultimaRodada = 0;
$jogosDaUltima = [];

if ($mostrado) {
    $idCampeonato = (int) $mostrado['id_campeonato'];
    $tabela = classificacao($idCampeonato, $clube);

    if ($emAndamento) {
        $proximoJogo  = jogoDoUsuario($idCampeonato, (int) $emAndamento['rodada_atual']);
        $ultimaRodada = (int) $emAndamento['rodada_atual'] - 1;
    } else {
        $ultimaRodada = (int) $mostrado['total_rodadas'];
    }
    if ($ultimaRodada >= 1) {
        $jogosDaUltima = jogosDaRodada($idCampeonato, $ultimaRodada);
    }
}

/** Nome e escudo de um lado do jogo (mandante NULL = clube do usuario). */
function ladoDoJogo(array $jogo, string $lado, array $clube): array
{
    if ($lado === 'mandante' && $jogo['id_mandante'] === null) {
        return [$clube['nome_time'], $clube['escudo'], true];
    }
    return [$jogo['nome_' . $lado], $jogo['escudo_' . $lado], false];
}

$tituloPagina  = 'Campeonato';
$mostrarVoltar = 'meu_time.php';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Campeonato</h1>
<p class="subtitulo">
    Pontos corridos: seu clube e mais <?= CAMPEONATO_RIVAIS ?> clubes, todos contra todos.
    Vitória vale 3 pontos e empate, 1.
</p>

<?php if ($emAndamento): ?>

    <!-- ---------- Proximo jogo ---------- -->
    <div class="caixa proximo-jogo">
        <div class="proximo-jogo-rodada">
            Campeonato nº <?= (int) $emAndamento['numero'] ?> &middot;
            Rodada <?= (int) $emAndamento['rodada_atual'] ?> de <?= (int) $emAndamento['total_rodadas'] ?>
        </div>

        <?php if ($proximoJogo): ?>
            <div class="proximo-jogo-confronto">
                <span class="proximo-jogo-time">
                    <img src="<?= h(caminhoEscudo($clube['escudo'])) ?>" alt="" referrerpolicy="no-referrer"
                         onerror="this.style.visibility='hidden'">
                    <?= h($clube['nome_time']) ?>
                </span>
                <span class="proximo-jogo-x">×</span>
                <span class="proximo-jogo-time">
                    <img src="<?= h(caminhoEscudo($proximoJogo['escudo_visitante'])) ?>" alt="" referrerpolicy="no-referrer"
                         onerror="this.style.visibility='hidden'">
                    <?= h($proximoJogo['nome_visitante']) ?>
                </span>
            </div>

            <?php if ($escalacaoOk): ?>
                <form method="post" action="campeonato.php">
                    <?php campoCsrf(); ?>
                    <input type="hidden" name="acao" value="jogar">
                    <button type="submit" class="botao">Jogar rodada <?= (int) $emAndamento['rodada_atual'] ?></button>
                </form>
            <?php else: ?>
                <p class="subtitulo" style="margin:0">
                    Complete a escalação em <a href="gerenciar_time.php">Gerenciar time</a> para jogar a rodada.
                </p>
            <?php endif; ?>
        <?php endif; ?>
    </div>

<?php else: ?>

    <?php if ($mostrado): ?>
        <!-- ---------- Resultado do ultimo campeonato ---------- -->
        <div class="faixa-campeonato">
            Campeonato nº <?= (int) $mostrado['numero'] ?> encerrado:
            <?php if ((int) $mostrado['posicao_final'] === 1): ?>
                <strong>seu time é o campeão!</strong>
            <?php else: ?>
                seu time terminou em <strong><?= (int) $mostrado['posicao_final'] ?>º lugar</strong>.
            <?php endif; ?>
            <?php if ((int) $mostrado['premio_moedas'] > 0): ?>
                Prêmio: <strong><?= (int) $mostrado['premio_moedas'] ?> moedas</strong>.
            <?php endif; ?>
        </div>
    <?php endif; ?>

    <!-- ---------- Comecar um campeonato ---------- -->
    <div class="caixa">
        <h2><?= $mostrado ? 'Novo campeonato' : 'Como funciona' ?></h2>
        <p style="margin-top:0">
            Seu clube enfrenta <?= CAMPEONATO_RIVAIS ?> clubes do Modo Mundo, sorteados entre os de força
            mais parecida com a do seu time, um por rodada e sempre jogando em casa. Os outros jogos de
            cada rodada são simulados ao mesmo tempo. Cada partida dá as moedas de sempre e, no fim,
            o campeão ganha <strong><?= PREMIO_CAMPEAO ?> moedas</strong>, o vice <strong><?= PREMIO_VICE ?></strong>
            e o terceiro colocado <strong><?= PREMIO_TERCEIRO ?></strong>.
        </p>
        <?php if ($escalacaoOk): ?>
            <form method="post" action="campeonato.php">
                <?php campoCsrf(); ?>
                <input type="hidden" name="acao" value="iniciar">
                <button type="submit" class="botao">Começar campeonato</button>
            </form>
        <?php else: ?>
            <p class="subtitulo" style="margin:0">
                Complete a escalação em <a href="gerenciar_time.php">Gerenciar time</a> para começar.
            </p>
        <?php endif; ?>
    </div>

<?php endif; ?>

<?php if ($tabela): ?>
    <!-- ---------- Classificacao ---------- -->
    <div class="caixa">
        <h2><?= $emAndamento ? 'Classificação' : 'Classificação final' ?></h2>
        <div class="classificacao-rolagem">
            <table class="classificacao">
                <thead>
                    <tr>
                        <th title="Posição">#</th>
                        <th class="col-time">Clube</th>
                        <th title="Pontos">P</th>
                        <th title="Jogos">J</th>
                        <th title="Vitórias">V</th>
                        <th title="Empates" class="col-ed">E</th>
                        <th title="Derrotas" class="col-ed">D</th>
                        <th title="Gols marcados" class="col-gols">GP</th>
                        <th title="Gols sofridos" class="col-gols">GC</th>
                        <th title="Saldo de gols">SG</th>
                    </tr>
                </thead>
                <tbody>
                <?php foreach ($tabela as $linha): ?>
                    <tr class="<?= $linha['usuario'] ? 'linha-usuario' : '' ?> <?= $linha['posicao'] <= 3 ? 'zona-premio' : '' ?>">
                        <td class="col-pos"><?= (int) $linha['posicao'] ?></td>
                        <td class="col-time">
                            <img src="<?= h(caminhoEscudo($linha['escudo'])) ?>" alt="" referrerpolicy="no-referrer"
                                 onerror="this.style.visibility='hidden'">
                            <?= h($linha['nome']) ?>
                        </td>
                        <td class="col-pontos"><?= (int) $linha['pontos'] ?></td>
                        <td><?= (int) $linha['jogos'] ?></td>
                        <td><?= (int) $linha['vitorias'] ?></td>
                        <td class="col-ed"><?= (int) $linha['empates'] ?></td>
                        <td class="col-ed"><?= (int) $linha['derrotas'] ?></td>
                        <td class="col-gols"><?= (int) $linha['gols_pro'] ?></td>
                        <td class="col-gols"><?= (int) $linha['gols_contra'] ?></td>
                        <td><?= (int) $linha['saldo'] > 0 ? '+' . (int) $linha['saldo'] : (int) $linha['saldo'] ?></td>
                    </tr>
                <?php endforeach; ?>
                </tbody>
            </table>
        </div>
        <p class="legenda-classificacao">
            Os três primeiros (em destaque) ganham prêmio. Desempate: vitórias, saldo de gols e gols marcados.
        </p>
    </div>
<?php endif; ?>

<?php if ($jogosDaUltima): ?>
    <!-- ---------- Resultados da ultima rodada ---------- -->
    <div class="caixa">
        <h2>Resultados da rodada <?= $ultimaRodada ?></h2>
        <ul class="resultados-rodada">
            <?php foreach ($jogosDaUltima as $jogo):
                [$nomeM, $escudoM, $usuarioM] = ladoDoJogo($jogo, 'mandante', $clube);
                [$nomeV, $escudoV]            = ladoDoJogo($jogo, 'visitante', $clube);
            ?>
                <li class="<?= $usuarioM ? 'jogo-usuario' : '' ?>">
                    <span class="time-casa">
                        <span><?= h($nomeM) ?></span>
                        <img src="<?= h(caminhoEscudo($escudoM)) ?>" alt="" referrerpolicy="no-referrer"
                             onerror="this.style.visibility='hidden'">
                    </span>
                    <?php if ($jogo['id_partida']): ?>
                        <a class="placar-curto" href="partida.php?id=<?= (int) $jogo['id_partida'] ?>"
                           title="Ver a partida"><?= (int) $jogo['gols_mandante'] ?> × <?= (int) $jogo['gols_visitante'] ?></a>
                    <?php else: ?>
                        <span class="placar-curto"><?= (int) $jogo['gols_mandante'] ?> × <?= (int) $jogo['gols_visitante'] ?></span>
                    <?php endif; ?>
                    <span class="time-fora">
                        <img src="<?= h(caminhoEscudo($escudoV)) ?>" alt="" referrerpolicy="no-referrer"
                             onerror="this.style.visibility='hidden'">
                        <span><?= h($nomeV) ?></span>
                    </span>
                </li>
            <?php endforeach; ?>
        </ul>
    </div>
<?php endif; ?>

<?php if ($finalizados): ?>
    <!-- ---------- Campeonatos anteriores ---------- -->
    <div class="caixa">
        <h2>Seus campeonatos</h2>
        <table class="tabela">
            <thead>
                <tr><th>Campeonato</th><th>Terminou em</th><th>Colocação</th><th>Prêmio</th></tr>
            </thead>
            <tbody>
            <?php foreach ($finalizados as $c): ?>
                <tr>
                    <td data-rotulo="Campeonato">Nº <?= (int) $c['numero'] ?></td>
                    <td data-rotulo="Terminou em"><?= h(date('d/m/Y H:i', strtotime($c['data_fim']))) ?></td>
                    <td data-rotulo="Colocação"><?= (int) $c['posicao_final'] === 1 ? 'Campeão' : (int) $c['posicao_final'] . 'º lugar' ?></td>
                    <td data-rotulo="Prêmio">
                        <?php if ((int) $c['premio_moedas'] > 0): ?>
                            <span style="color:var(--amarelo);font-weight:700">+<?= (int) $c['premio_moedas'] ?></span>
                        <?php else: ?>
                            <span style="color:var(--texto-fraco)">—</span>
                        <?php endif; ?>
                    </td>
                </tr>
            <?php endforeach; ?>
            </tbody>
        </table>
    </div>
<?php endif; ?>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

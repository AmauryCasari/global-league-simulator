<?php
/* =====================================================================
   TELA DO GERENCIAMENTO DO TIME (Figuras 26 a 28) - RF3 + RF13
   Campo de futebol com as 11 posicoes clicaveis. Ao clicar numa posicao,
   abre um painel lateral com os jogadores da COLECAO que servem para
   aquela vaga. O botao "Confirmar" salva a escalacao.
   Msg3: "Tática e escalação definidas com sucesso"
       / "Escalação incompleta ou parâmetros ausentes"
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';

$_SESSION['modo_jogo'] = 'Meu Time';

/* Veio do botao "Alterar time" da tela de formacoes (?partida=1): depois de
   salvar, volta direto para a partida que estava para comecar. Trocar o
   esquema/estilo recarrega a tela com ?esquema=..., e isso mantem o aviso;
   entrar de novo pelo menu do Meu Time (sem esses parametros) desliga. */
if (isset($_GET['partida'])) {
    $_SESSION['alterar_antes_da_partida'] = true;
} elseif ($_SERVER['REQUEST_METHOD'] === 'GET' && !isset($_GET['esquema'])) {
    unset($_SESSION['alterar_antes_da_partida']);
}
$voltarParaPartida = !empty($_SESSION['alterar_antes_da_partida'])
                  && !empty($_SESSION['adversario_escolhido']);

$clube = timeDoUsuario(idUsuario());
if (!$clube) {
    definirAviso('Msg13', 'erro');
    irPara('criar_time.php');
}

$colecao = jogadoresDaColecao(idUsuario());

/* ---- Tatica atual (salva no banco ou o padrao) --------------------- */
$escalacaoSalva = carregarEscalacao(idUsuario(), 'Meu Time');
$esquema = $_REQUEST['esquema'] ?? ($escalacaoSalva['esquema_tatico'] ?? '4-4-2');
$estilo  = $_REQUEST['estilo']  ?? ($escalacaoSalva['estilo_jogo']    ?? 'Equilibrado');
if (!isset(ESQUEMAS[$esquema])) { $esquema = '4-4-2'; }
if (!isset(ESTILOS[$estilo]))   { $estilo  = 'Equilibrado'; }

/* ===================== SALVAR (POST) ================================ */
if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    if (!validarCsrf()) {
        definirAvisoTexto('Sessão expirada. Tente novamente.', 'erro');
        irPara('gerenciar_time.php');
    }

    $acao = $_POST['acao'] ?? 'salvar';

    /* ---- Botao "Escalar automaticamente":
       usa a mesma funcao do Modo Mundo, mas com as cartas da colecao. */
    if ($acao === 'auto') {

        if (count($colecao) < 11) {
            definirAvisoTexto(
                'Você precisa de pelo menos 11 jogadores na coleção. '
                . 'Compre pacotes na loja para completar o elenco.', 'erro');
            irPara('gerenciar_time.php?esquema=' . urlencode($esquema) . '&estilo=' . urlencode($estilo));
        }

        $automatica = montarEscalacaoAutomatica($colecao, $esquema);
        $ids = [];
        foreach (ESQUEMAS[$esquema]['vagas'] as $indice => $vaga) {
            $ids[] = isset($automatica[$indice]) ? (int) $automatica[$indice]['id_jogador'] : 0;
        }
        $idsTitulares = $ids;

    } else {
        /* ---- Botao "Confirmar": recebe os ids escolhidos no campo,
           separados por virgula, na ordem das 11 vagas. */
        $texto = trim($_POST['titulares'] ?? '');
        $idsTitulares = ($texto === '') ? [] : array_map('intval', explode(',', $texto));
    }

    /* ---- Validacoes do RF3 (feitas no servidor, nunca so no navegador) */
    $idsDaColecao = array_map('intval', array_column($colecao, 'id_jogador'));

    $completa = (count($idsTitulares) === 11)
             && !in_array(0, $idsTitulares, true)
             && (count(array_unique($idsTitulares)) === 11)
             && (count(array_diff($idsTitulares, $idsDaColecao)) === 0);

    if (!$completa) {
        definirAviso('Msg3', 'erro');   // "Escalação incompleta ou parâmetros ausentes"
        irPara('gerenciar_time.php?esquema=' . urlencode($esquema) . '&estilo=' . urlencode($estilo));
    }

    $voltaParaTela = 'gerenciar_time.php?esquema=' . urlencode($esquema) . '&estilo=' . urlencode($estilo);

    /* ---- "Escalar automaticamente" com o time ja escalado desse jeito:
       nao muda nada, so avisa e continua na tela. */
    if ($acao === 'auto' && $escalacaoSalva
        && $escalacaoSalva['esquema_tatico'] === $esquema && $escalacaoSalva['estilo_jogo'] === $estilo
        && array_map('intval', array_column($escalacaoSalva['titulares'], 'id_jogador')) === $idsTitulares) {
        definirAvisoTexto('Seu time já está escalado com os melhores jogadores para o ' . $esquema . '.', 'ok');
        irPara($voltaParaTela);
    }

    // ---- Salva a tatica + os titulares
    salvarEscalacao(idUsuario(), 'Meu Time', $esquema, $estilo, $idsTitulares);

    /* ---- Atualiza o nivel de forca do clube (media dos titulares).
       Esse numero e usado no RF14 para sortear um adversario do nivel
       do usuario.

       Monta a lista NA ORDEM DAS VAGAS (e nao na ordem da colecao) e cola
       a vaga de cada um, para o desconto de quem esta fora de posicao
       entrar na conta. */
    $porId = [];
    foreach ($colecao as $j) {
        $porId[(int) $j['id_jogador']] = $j;
    }
    $titularesEscolhidos = [];
    foreach ($idsTitulares as $idJogador) {
        if (isset($porId[(int) $idJogador])) {
            $titularesEscolhidos[] = $porId[(int) $idJogador];
        }
    }

    $forcaTime = mediaForca(anexarVagas($titularesEscolhidos, $esquema));
    $atualiza = conectar()->prepare('UPDATE time_usuario SET nivel_forca = ? WHERE id_usuario = ?');
    $atualiza->execute([$forcaTime, idUsuario()]);

    /* "Escalar automaticamente": fica na tela, mostrando o time escalado */
    if ($acao === 'auto') {
        definirAvisoTexto('Time escalado automaticamente com os melhores jogadores da coleção para o '
                          . $esquema . '.', 'ok');
        irPara($voltaParaTela);
    }

    definirAviso('Msg3', 'ok');         // "Tática e escalação definidas com sucesso"
    if ($voltarParaPartida) {
        unset($_SESSION['alterar_antes_da_partida']);
        irPara('formacoes.php');        // volta para a partida, ja com o time novo
    }
    irPara('meu_time.php');
}

/* ===================== MONTA A TELA (GET) =========================== */

// Escalacao atual, na ordem das vagas
$titularesAtuais = [];
if ($escalacaoSalva && $escalacaoSalva['esquema_tatico'] === $esquema) {
    foreach ($escalacaoSalva['titulares'] as $i => $jogador) {
        $titularesAtuais[$i] = (int) $jogador['id_jogador'];
    }
}

$tituloPagina  = 'Gerenciar time';
$mostrarVoltar = $voltarParaPartida ? 'formacoes.php' : 'meu_time.php';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Gerenciar <?= h($clube['nome_time']) ?></h1>
<p class="subtitulo">Clique em uma posição do campo para escolher o jogador daquela vaga.</p>

<?php foreach (jogadoresSuspensos(idUsuario()) as $nomeSuspenso): ?>
    <div class="aviso-fixo">
        <strong><?= h($nomeSuspenso) ?></strong> está suspenso para a próxima partida (foi expulso na última).
        Se ele estiver escalado, o melhor reserva entra no lugar dele só nesse jogo.
    </div>
<?php endforeach; ?>

<?php if (count($colecao) < 11): ?>
    <div class="aviso-fixo">
        Você tem <?= h(plural(count($colecao), 'jogador', 'jogadores')) ?> na coleção e precisa de 11 para escalar um time.
        <a href="loja.php">Compre pacotes na loja</a> para completar o elenco.
    </div>
<?php endif; ?>

<!-- Trocar o esquema recarrega a tela com a nova formacao. Trocar o estilo NAO
     recarrega (isso desfazia as trocas ainda nao confirmadas no campo): o
     js/gerenciar_time.js so atualiza o texto e o valor enviado pelos formularios. -->
<form method="get" action="gerenciar_time.php" class="caixa" id="form-tatica">
    <div class="duas-colunas">
        <div>
            <label for="esquema">Esquema tático</label>
            <select id="esquema" name="esquema" onchange="document.getElementById('form-tatica').submit()">
                <?php foreach (array_keys(ESQUEMAS) as $opcao): ?>
                    <option value="<?= h($opcao) ?>" <?= $opcao === $esquema ? 'selected' : '' ?>>
                        <?= h($opcao) ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>
        <div>
            <label for="estilo">Estilo de jogo</label>
            <select id="estilo" name="estilo">
                <?php foreach (ESTILOS as $nomeEstilo => $dados): ?>
                    <option value="<?= h($nomeEstilo) ?>" <?= $nomeEstilo === $estilo ? 'selected' : '' ?>>
                        <?= h($nomeEstilo) ?>
                    </option>
                <?php endforeach; ?>
            </select>
        </div>
    </div>
    <p class="subtitulo" style="margin:14px 0 0" id="texto-estilo">
        <strong><?= h($estilo) ?>:</strong> <?= h(ESTILOS[$estilo]['texto']) ?>
    </p>
</form>

<div class="duas-colunas colunas-escalacao">

    <div class="caixa">
        <h2><?= h($esquema) ?></h2>
        <!-- O campo e desenhado pelo JavaScript (js/gerenciar_time.js) -->
        <div id="area-campo"></div>
        <p class="subtitulo" style="text-align:center;margin-top:14px" id="resumo-escalacao"></p>
    </div>

    <div class="caixa">
        <h2>Escalação</h2>
        <ul class="lista-titulares" id="lista-titulares"></ul>

        <form method="post" action="gerenciar_time.php" id="form-salvar" style="margin-top:18px">
            <?php campoCsrf(); ?>
            <input type="hidden" name="acao" value="salvar">
            <input type="hidden" name="esquema" value="<?= h($esquema) ?>">
            <input type="hidden" name="estilo"  value="<?= h($estilo) ?>">
            <input type="hidden" name="titulares" id="campo-titulares" value="">
            <button type="submit" class="botao botao-largo" id="botao-confirmar">Confirmar</button>
        </form>

        <form method="post" action="gerenciar_time.php" style="margin-top:10px">
            <?php campoCsrf(); ?>
            <input type="hidden" name="acao" value="auto">
            <input type="hidden" name="esquema" value="<?= h($esquema) ?>">
            <input type="hidden" name="estilo"  value="<?= h($estilo) ?>">
            <button type="submit" class="botao botao-cinza botao-largo" style="margin-top:0">
                Escalar automaticamente
            </button>
        </form>

    </div>

</div>

<!-- Painel lateral com os jogadores disponiveis para a vaga clicada -->
<div class="painel-lateral" id="painel-jogadores">
    <button type="button" class="painel-fechar" id="fechar-painel">&times;</button>
    <h3 id="painel-titulo">Escolher jogador</h3>
    <p class="subtitulo" id="painel-subtitulo"></p>
    <div id="painel-lista"></div>
</div>

<script>
/* Dados que o PHP envia para o JavaScript montar a tela */
const VAGAS      = <?= json_encode(ESQUEMAS[$esquema]['vagas'], JSON_UNESCAPED_UNICODE) ?>;
const COLECAO    = <?= json_encode(array_map(fn($j) => [
                        'id'                  => (int) $j['id_jogador'],
                        'nome'                => $j['nome'],
                        'posicao'             => $j['posicao'],
                        'raridade'            => $j['raridade'],
                        'forca'               => (int) $j['forca_geral'],
                        'clube'               => $j['nome_time'],
                        'posicoesSecundarias' => $j['posicoes_secundarias'],
                    ], $colecao), JSON_UNESCAPED_UNICODE) ?>;
const COMPATIVEIS = <?= json_encode(POSICOES_COMPATIVEIS, JSON_UNESCAPED_UNICODE) ?>;
const ESCALACAO_INICIAL = <?= json_encode($titularesAtuais, JSON_UNESCAPED_UNICODE) ?>;
const COR_TIME = <?= json_encode($clube['cor_principal']) ?>;
/* Explicacao de cada estilo de jogo, para trocar o texto sem recarregar a tela */
const ESTILOS_TEXTO = <?= json_encode(array_map(fn($e) => $e['texto'], ESTILOS), JSON_UNESCAPED_UNICODE) ?>;

/* Descontos de over de quem joga fora de posicao. Vem do PHP para a regra
   existir num lugar so: se ela mudar em funcoes.php, muda aqui junto e o
   que a tela mostra nunca fica diferente do que a simulacao calcula. */
const PENALIDADES = <?= json_encode([
    'porDistancia' => array_values(PENALIDADE_POSICAO),
    'incompativel' => PENALIDADE_INCOMPATIVEL,
    'goleiro'      => PENALIDADE_GOLEIRO,
    'minima'       => FORCA_MINIMA_POSICAO,
]) ?>;
</script>
<script src="js/gerenciar_time.js?v=15"></script>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

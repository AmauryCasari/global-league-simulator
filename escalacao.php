<?php
/* =====================================================================
   TELA DA ESCALACAO (Figura 19) - RF3 Configurar Tatica
   Modo Mundo. Mostra o campo com as 11 vagas CLICAVEIS: o sistema ja
   entra com a escalacao automatica (os melhores do elenco para cada
   posicao) e o usuario pode trocar quem joga em cada vaga, escolhendo
   qualquer jogador do elenco do time real -- inclusive alguem fora da
   posicao natural, pagando o desconto de over do forcaNaPosicao().
   O campo e o painel lateral sao desenhados por js/gerenciar_time.js,
   o mesmo arquivo usado no Modo Meu Time.
   No Modo Meu Time quem escala e o usuario, na tela "Gerenciar Time".
   Msg3: "Tática e escalação definidas com sucesso"
       / "Escalação incompleta ou parâmetros ausentes"
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';

$modo = $_SESSION['modo_jogo'] ?? '';

// No Modo Meu Time os titulares sao escolhidos na outra tela
if ($modo === 'Meu Time') {
    irPara('gerenciar_time.php');
}

// Precisa ter escolhido time e adversario (RF10 e RF12)
if (empty($_SESSION['time_escolhido']) || empty($_SESSION['adversario_escolhido'])) {

    /* Se o time continua escolhido e so falta o adversario, o usuario
       provavelmente voltou para ca depois de a partida ja ter sido
       simulada. Nesse caso mantemos o time dele e pedimos so o novo
       adversario, em vez de jogar tudo fora e voltar para o inicio. */
    if (!empty($_SESSION['time_escolhido'])) {
        definirAvisoTexto(
            'Essa partida já foi simulada. Escolha um adversário para jogar de novo.', 'erro');
        irPara('mundo_adversario.php');
    }

    definirAviso('Msg3', 'erro');       // "Escalação incompleta ou parâmetros ausentes"
    irPara('mundo_time.php');
}

$idMeuTime     = (int) $_SESSION['time_escolhido'];
$idAdversario  = (int) $_SESSION['adversario_escolhido'];

// Dados dos dois times
$busca = conectar()->prepare('SELECT * FROM times_reais WHERE id_time_real = ?');
$busca->execute([$idMeuTime]);
$meuTime = $busca->fetch();

$busca->execute([$idAdversario]);
$adversario = $busca->fetch();

if (!$meuTime || !$adversario) {
    definirAviso('Msg10', 'erro');
    irPara('mundo_time.php');
}

/* ---- Esquema e estilo escolhidos ----------------------------------- */
$esquema = $_REQUEST['esquema'] ?? ($_SESSION['esquema_tatico'] ?? '4-4-2');
$estilo  = $_REQUEST['estilo']  ?? ($_SESSION['estilo_jogo']    ?? 'Equilibrado');

// Valida: so aceita valores que existem nas listas do sistema
if (!isset(ESQUEMAS[$esquema])) { $esquema = '4-4-2'; }
if (!isset(ESTILOS[$estilo]))   { $estilo  = 'Equilibrado'; }

// Elenco completo do time escolhido (os titulares e os reservas)
$elenco      = jogadoresDoTime($idMeuTime);
$idsDoElenco = array_map('intval', array_column($elenco, 'id_jogador'));

/** Endereco desta tela mantendo o esquema e o estilo atuais. */
function voltarParaEscalacao(string $esquema, string $estilo): string
{
    return 'escalacao.php?esquema=' . urlencode($esquema) . '&estilo=' . urlencode($estilo);
}

/** Ids da escalacao automatica, na ordem das vagas do esquema. */
function idsDaEscalacaoAutomatica(array $elenco, string $esquema): array
{
    $automatica = montarEscalacaoAutomatica($elenco, $esquema);

    $ids = [];
    foreach (ESQUEMAS[$esquema]['vagas'] as $indice => $vaga) {
        $ids[] = isset($automatica[$indice]) ? (int) $automatica[$indice]['id_jogador'] : 0;
    }
    return $ids;
}

/* ===================== SALVAR (POST) ================================ */
if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    if (!validarCsrf()) {
        definirAvisoTexto('Sessão expirada. Tente novamente.', 'erro');
        irPara('escalacao.php');
    }

    $acao = $_POST['acao'] ?? 'salvar';

    if ($acao === 'auto') {
        /* Botao "Escalar automaticamente": joga fora as trocas manuais e
           volta para a escalacao que o proprio sistema monta. */
        $idsTitulares = idsDaEscalacaoAutomatica($elenco, $esquema);
    } else {
        /* Botao "Confirmar tática": recebe os ids escolhidos no campo,
           separados por virgula, na ordem das 11 vagas. */
        $texto = trim($_POST['titulares'] ?? '');
        $idsTitulares = ($texto === '') ? [] : array_map('intval', explode(',', $texto));
    }

    /* ---- Validacoes do RF3 (feitas no servidor, nunca so no navegador).
       Alem dos 11 diferentes, todos precisam ser do elenco deste time --
       senao daria para escalar jogador de outro clube mexendo no HTML. */
    $completa = (count($idsTitulares) === 11)
             && !in_array(0, $idsTitulares, true)
             && (count(array_unique($idsTitulares)) === 11)
             && (count(array_diff($idsTitulares, $idsDoElenco)) === 0);

    if (!$completa) {
        definirAviso('Msg3', 'erro');   // "Escalação incompleta ou parâmetros ausentes"
        irPara(voltarParaEscalacao($esquema, $estilo));
    }

    salvarEscalacao(idUsuario(), 'Mundo', $esquema, $estilo, $idsTitulares);

    $_SESSION['esquema_tatico'] = $esquema;
    $_SESSION['estilo_jogo']    = $estilo;

    // "Escalar automaticamente" so refaz a escalacao: continua nesta tela
    if ($acao === 'auto') {
        definirAvisoTexto('Escalação automática aplicada.', 'ok');
        irPara(voltarParaEscalacao($esquema, $estilo));
    }

    definirAviso('Msg3', 'ok');     // "Tática e escalação definidas com sucesso"
    irPara('formacoes.php');
}

/* ===================== MONTA A TELA (GET) =========================== */

/* Escalacao com que a tela abre: a que o usuario confirmou, se ela ainda
   servir para este time e este esquema; senao, a automatica. Assim o Modo
   Mundo continua funcionando sozinho para quem nao quiser mexer em nada. */
$titularesSalvos = titularesSalvosDoMundo(idUsuario(), $elenco, $esquema);

$titularesAtuais = $titularesSalvos !== null
    ? array_map('intval', array_column($titularesSalvos, 'id_jogador'))
    : idsDaEscalacaoAutomatica($elenco, $esquema);

$tituloPagina  = 'Escalação';
$mostrarVoltar = 'mundo_adversario.php';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Escalação: <?= h($meuTime['nome_time']) ?></h1>

<!-- Trocar o esquema recarrega a tela com a nova formacao. Trocar o estilo NAO
     recarrega (isso desfazia as trocas ainda nao confirmadas no campo): o
     js/gerenciar_time.js so atualiza o texto e o valor enviado pelos formularios. -->
<form method="get" action="escalacao.php" class="caixa" id="form-tatica">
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
        <h2>Titulares</h2>
        <ul class="lista-titulares" id="lista-titulares"></ul>

        <form method="post" action="escalacao.php" id="form-salvar" style="margin-top:18px">
            <?php campoCsrf(); ?>
            <input type="hidden" name="acao" value="salvar">
            <input type="hidden" name="esquema" value="<?= h($esquema) ?>">
            <input type="hidden" name="estilo"  value="<?= h($estilo) ?>">
            <input type="hidden" name="titulares" id="campo-titulares" value="">
            <button type="submit" class="botao botao-largo" id="botao-confirmar" data-rotulo="Confirmar tática">Confirmar tática</button>
        </form>

        <form method="post" action="escalacao.php" style="margin-top:10px">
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
/* Dados que o PHP envia para o JavaScript montar a tela. Sao os mesmos
   nomes usados em gerenciar_time.php, porque as duas telas compartilham o
   js/gerenciar_time.js. A diferenca e que aqui a "COLECAO" e o elenco do
   time real escolhido, e nao as cartas do usuario. */
const VAGAS      = <?= json_encode(ESQUEMAS[$esquema]['vagas'], JSON_UNESCAPED_UNICODE) ?>;
const COLECAO    = <?= json_encode(array_map(fn($j) => [
                        'id'                  => (int) $j['id_jogador'],
                        'nome'                => $j['nome'],
                        'posicao'             => $j['posicao'],
                        'raridade'            => $j['raridade'],
                        'forca'               => (int) $j['forca_geral'],
                        'clube'               => $meuTime['nome_time'],
                        'posicoesSecundarias' => $j['posicoes_secundarias'],
                    ], $elenco), JSON_UNESCAPED_UNICODE) ?>;
const COMPATIVEIS = <?= json_encode(POSICOES_COMPATIVEIS, JSON_UNESCAPED_UNICODE) ?>;
const ESCALACAO_INICIAL = <?= json_encode($titularesAtuais, JSON_UNESCAPED_UNICODE) ?>;
const COR_TIME = <?= json_encode($meuTime['cor_principal'] ?? '#C9962F') ?>;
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

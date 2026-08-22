<?php
/* =====================================================================
   TELA DA LOJA (Figura 23) - RF6 Visualizar Loja e RF7 Comprar Pacote
   Cada pacote mostra: Nome, Custo em moedas, Raridade dos jogadores e
   Quantidade de jogadores por pacote. O saldo do usuario fica no topo.

   Fluxo do RF7: selecao do pacote -> confirmacao -> debito automatico.
   Msg6: "Vitrine de pacotes da loja exibida em tela" / "Loja indisponível no momento"
   Msg7: "Compra realizada com sucesso" / "Saldo de moedas virtuais insuficiente"
   ===================================================================== */

require_once __DIR__ . '/php/includes/protege.php';

$banco = conectar();

/* =================== COMPRA (recebe o POST) ========================= */
if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    if (!validarCsrf()) {
        definirAvisoTexto('Sessão expirada. Tente novamente.', 'erro');
        irPara('loja.php');
    }

    $idPacote = (int) ($_POST['id_pacote'] ?? 0);

    // ---- Dados do pacote
    $busca = $banco->prepare('SELECT * FROM pacotes_loja WHERE id_pacote = ?');
    $busca->execute([$idPacote]);
    $pacote = $busca->fetch();

    if (!$pacote) {
        definirAviso('Msg6', 'erro');       // "Loja indisponível no momento"
        irPara('loja.php');
    }

    // ---- Cartas que podem sair deste pacote
    $buscaCartas = $banco->prepare(
        'SELECT j.id_jogador, j.nome, j.posicao, j.raridade, j.forca_geral
         FROM pacotes_jogadores pj
         JOIN jogadores j ON j.id_jogador = pj.id_jogador
         WHERE pj.id_pacote = ?'
    );
    $buscaCartas->execute([$idPacote]);
    $cartasPossiveis = $buscaCartas->fetchAll();

    if (empty($cartasPossiveis)) {
        definirAviso('Msg6', 'erro');
        irPara('loja.php');
    }

    /* ---- Compra dentro de uma TRANSACAO (RNF03) --------------------
       O passo importante e o UPDATE com "AND saldo_moedas >= custo":
       o proprio banco so desconta se o dinheiro estiver la. Se o usuario
       clicar duas vezes bem rapido, a segunda compra nao passa. */
    try {
        $banco->beginTransaction();

        $debita = $banco->prepare(
            'UPDATE usuario SET saldo_moedas = saldo_moedas - ?
             WHERE id_usuario = ? AND saldo_moedas >= ?'
        );
        $debita->execute([(int) $pacote['custo_moedas'], idUsuario(), (int) $pacote['custo_moedas']]);

        // rowCount() = 0 significa que o saldo era insuficiente
        if ($debita->rowCount() === 0) {
            $banco->rollBack();
            definirAviso('Msg7', 'erro');   // "Saldo de moedas virtuais insuficiente"
            irPara('loja.php');
        }

        // ---- Sorteia as cartas do pacote
        $ganhas = sortearCartasDoPacote($cartasPossiveis, (int) $pacote['quantidade_jogadores']);

        // ---- Guarda na colecao (soma copia se o usuario ja tiver a carta)
        $procura = $banco->prepare(
            'SELECT id_colecao, quantidade_copias FROM colecao_usuario
             WHERE id_usuario = ? AND id_jogador = ?'
        );
        $somaCopia = $banco->prepare(
            'UPDATE colecao_usuario SET quantidade_copias = quantidade_copias + 1
             WHERE id_colecao = ?'
        );
        $novaCarta = $banco->prepare(
            'INSERT INTO colecao_usuario (id_usuario, id_jogador, quantidade_copias)
             VALUES (?, ?, 1)'
        );

        foreach ($ganhas as $carta) {
            $procura->execute([idUsuario(), (int) $carta['id_jogador']]);
            $jaTem = $procura->fetch();

            if ($jaTem) {
                $somaCopia->execute([(int) $jaTem['id_colecao']]);
            } else {
                $novaCarta->execute([idUsuario(), (int) $carta['id_jogador']]);
            }
        }

        $banco->commit();
    } catch (PDOException $e) {
        if ($banco->inTransaction()) {
            $banco->rollBack();
        }
        error_log('Erro na compra: ' . $e->getMessage());
        definirAviso('Msg6', 'erro');
        irPara('loja.php');
    }

    // Guarda o resultado na sessao para a tela de abertura do pacote
    $_SESSION['pacote_aberto'] = [
        'nome_pacote' => $pacote['nome_pacote'],
        'cartas'      => $ganhas,
    ];

    definirAviso('Msg7', 'ok');             // "Compra realizada com sucesso"
    irPara('abrir_pacote.php');
}

/**
 * Sorteia as cartas de um pacote.
 * Cartas mais raras tem menos "bilhetes" na rifa, entao saem menos.
 * Pode repetir carta -- ai o usuario ganha uma copia extra.
 */
function sortearCartasDoPacote(array $cartasPossiveis, int $quantidade): array
{
    $pesoPorRaridade = ['Comum' => 40, 'Raro' => 26, 'Epico' => 12, 'Lendario' => 4];

    $roleta = [];
    foreach ($cartasPossiveis as $indice => $carta) {
        $peso = $pesoPorRaridade[$carta['raridade']] ?? 10;
        for ($i = 0; $i < $peso; $i++) {
            $roleta[] = $indice;
        }
    }

    $sorteadas = [];
    for ($i = 0; $i < $quantidade; $i++) {
        $sorteadas[] = $cartasPossiveis[$roleta[array_rand($roleta)]];
    }

    return $sorteadas;
}

/* =================== VITRINE (RF6) ================================== */
try {
    $pacotes = $banco->query(
        'SELECT id_pacote, nome_pacote, icone, custo_moedas, raridade_contida, quantidade_jogadores
         FROM pacotes_loja ORDER BY custo_moedas'
    )->fetchAll();
} catch (PDOException $e) {
    $pacotes = [];
}

$saldo = saldoUsuario();

// Se o usuario clicou em "Comprar", mostramos a tela de confirmacao
$idConfirmar   = (int) ($_GET['confirmar'] ?? 0);
$pacoteConfirm = null;
foreach ($pacotes as $p) {
    if ((int) $p['id_pacote'] === $idConfirmar) { $pacoteConfirm = $p; break; }
}

$tituloPagina  = 'Loja';
$mostrarVoltar = 'menu.php';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Loja de pacotes</h1>

<?php if (empty($pacotes)): ?>

    <div class="aviso aviso-erro"><?= h(msg('Msg6', 'erro')) ?></div>
    <div class="caixa-vazia">Nenhum pacote disponível. Verifique se o banco de dados foi importado.</div>

<?php else: ?>

    <div class="aviso aviso-ok"><?= h(msg('Msg6', 'ok')) ?></div>

    <p class="subtitulo">
        Seu saldo: <strong style="color:var(--amarelo)"><?= $saldo ?> moedas</strong>.
        Ganhe mais moedas jogando partidas no modo <a href="modo.php">Meu Time</a>.
    </p>

    <?php if ($pacoteConfirm): ?>
        <!-- ---------- Passo 2 do RF7: confirmacao da compra ---------- -->
        <div class="caixa" style="border-color:var(--azul)">
            <h2>Confirmar compra</h2>
            <p>
                Você está comprando o pacote <strong><?= h($pacoteConfirm['nome_pacote']) ?></strong>
                por <strong style="color:var(--amarelo)"><?= (int) $pacoteConfirm['custo_moedas'] ?> moedas</strong>.
            </p>
            <p class="subtitulo">
                Ele contém <?= (int) $pacoteConfirm['quantidade_jogadores'] ?> jogador(es)
                da raridade: <?= h($pacoteConfirm['raridade_contida']) ?>.<br>
                Saldo atual: <?= $saldo ?> moedas &rarr;
                saldo depois: <?= $saldo - (int) $pacoteConfirm['custo_moedas'] ?> moedas.
            </p>

            <?php if ($saldo < (int) $pacoteConfirm['custo_moedas']): ?>
                <div class="aviso aviso-erro"><?= h(msg('Msg7', 'erro')) ?></div>
                <a class="botao botao-cinza" href="loja.php">Voltar para a loja</a>
            <?php else: ?>
                <form method="post" action="loja.php" class="linha-botoes">
                    <?php campoCsrf(); ?>
                    <input type="hidden" name="id_pacote" value="<?= (int) $pacoteConfirm['id_pacote'] ?>">
                    <button type="submit" class="botao botao-verde">Confirmar compra</button>
                    <a class="botao botao-cinza" href="loja.php">Cancelar</a>
                </form>
            <?php endif; ?>
        </div>
    <?php endif; ?>

    <!-- ---------- Passo 1 do RF7: vitrine e selecao ---------- -->
    <div class="grade-pacotes">
        <?php foreach ($pacotes as $p):
            $podeComprar = $saldo >= (int) $p['custo_moedas'];

            /* Icone do pacote: mesma ideia da caminhoEscudo() dos times --
               "icone" vazio usa o arquivo antigo pacote_N.svg (se existir);
               comecando com http(s) e uma URL externa (logo do campeonato);
               qualquer outro valor e um arquivo dentro de /img (usado
               quando a logo precisou ser baixada por bloqueio de CORS/CORP
               do site de origem, como a Copa do Mundo). */
            $icone = trim($p['icone'] ?? '');
            if ($icone === '') {
                $iconeCaminho = 'img/pacote_' . (int) $p['id_pacote'] . '.svg';
                $temIcone     = is_file(__DIR__ . '/' . $iconeCaminho);
            } elseif (str_starts_with($icone, 'http://') || str_starts_with($icone, 'https://')) {
                $iconeCaminho = $icone;
                $temIcone     = true;
            } else {
                $iconeCaminho = 'img/' . $icone;
                $temIcone     = is_file(__DIR__ . '/' . $iconeCaminho);
            }
        ?>
            <div class="pacote">
                <?php if ($temIcone): ?>
                    <img src="<?= h($iconeCaminho) ?>" alt="" class="pacote-icone" referrerpolicy="no-referrer">
                <?php else: ?>
                    <div class="icone">&#127183;</div>
                <?php endif; ?>

                <div class="nome-pacote"><?= h($p['nome_pacote']) ?></div>
                <div class="info">Raridade: <?= h($p['raridade_contida']) ?></div>
                <div class="info"><?= (int) $p['quantidade_jogadores'] ?> jogadores por pacote</div>
                <div class="custo"><?= (int) $p['custo_moedas'] ?> moedas</div>

                <?php if ($podeComprar): ?>
                    <a class="botao" href="loja.php?confirmar=<?= (int) $p['id_pacote'] ?>">Comprar</a>
                <?php else: ?>
                    <span class="botao botao-desativado">Saldo insuficiente</span>
                <?php endif; ?>
            </div>
        <?php endforeach; ?>
    </div>

<?php endif; ?>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

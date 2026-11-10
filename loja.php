<?php
/* =====================================================================
   TELA DA LOJA (Figura 23) - RF6 Visualizar Loja e RF7 Comprar Pacote
   Cada pacote mostra: Nome, Custo em moedas e a Quantidade de jogadores
   por pacote. Na confirmacao aparece a lista de quem pode vir, com a
   chance de cada faixa de over. O saldo do usuario fica no topo.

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

    // ---- Cartas que podem sair deste pacote (com o clube, para o escudo na abertura)
    $buscaCartas = $banco->prepare(
        'SELECT j.id_jogador, j.nome, j.posicao, j.raridade, j.forca_geral, t.nome_time, t.escudo,
                l.nome_liga, l.imagem AS imagem_liga
         FROM pacotes_jogadores pj
         JOIN jogadores j   ON j.id_jogador = pj.id_jogador
         JOIN times_reais t ON t.id_time_real = j.id_time_real
         LEFT JOIN ligas l  ON l.id_liga = t.id_liga
         WHERE pj.id_pacote = ?'
    );
    $buscaCartas->execute([$idPacote]);
    $cartasPossiveis = $buscaCartas->fetchAll();

    $bilhetes = bilhetesDoPacote($pacote['nome_pacote']);
    if (empty(chancesDoPacote($cartasPossiveis, $bilhetes))) {
        definirAviso('Msg6', 'erro');
        irPara('loja.php');
    }

    /* ---- Compra dentro de uma TRANSACAO (RNF03) --------------------
       O passo importante e o UPDATE com "AND saldo_moedas >= custo":
       o proprio banco so desconta se o dinheiro estiver la, entao o saldo
       nunca fica negativo, nem com dois pedidos chegando juntos. (O duplo
       clique no botao e barrado antes, no navegador: ver js/geral.js.) */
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
        $ganhas = sortearCartasDoPacote($cartasPossiveis, (int) $pacote['quantidade_jogadores'], $bilhetes);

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

/** Faixa do over (indice de FAIXAS_OVER): 0 = ate 74, 1 = 75 a 79, 2 = 80 a 84, 3 = 85 a 89, 4 = 90 ou mais. */
function faixaDoOver(int $over): ?int
{
    $faixa = null;
    foreach (FAIXAS_OVER as $indice => $inicio) {
        if ($over >= $inicio) {
            $faixa = $indice;
        }
    }
    return $faixa;
}

/** Texto da faixa: "75 a 79", ..., "90 ou mais". */
function rotuloDaFaixa(int $faixa): string
{
    $inicio = FAIXAS_OVER[$faixa];
    if ($inicio === 0) {
        return 'até ' . (FAIXAS_OVER[$faixa + 1] - 1);
    }
    return isset(FAIXAS_OVER[$faixa + 1])
        ? $inicio . ' a ' . (FAIXAS_OVER[$faixa + 1] - 1)
        : $inicio . ' ou mais';
}

/** Bilhetes de um jogador em cada faixa, para este pacote (config.php). */
function bilhetesDoPacote(string $nomePacote): array
{
    return BILHETES_PACOTE[$nomePacote] ?? BILHETES_PACOTE['padrao'];
}

/** Quantos bilhetes a carta tem no sorteio (0 = nao sai). */
function bilhetesDaCarta(array $carta, array $bilhetes): int
{
    $faixa = faixaDoOver((int) $carta['forca_geral']);
    return $faixa === null ? 0 : (int) ($bilhetes[$faixa] ?? 0);
}

/**
 * Chance (em %) de uma carta do pacote cair em cada faixa de over:
 * bilhetes da faixa / bilhetes do pacote inteiro. So aparecem as faixas
 * que podem sair. E o que a tela de confirmacao mostra.
 */
function chancesDoPacote(array $cartasPossiveis, array $bilhetes): array
{
    $porFaixa = [];
    $total = 0;
    foreach ($cartasPossiveis as $carta) {
        $b = bilhetesDaCarta($carta, $bilhetes);
        if ($b > 0) {
            $faixa = faixaDoOver((int) $carta['forca_geral']);
            $porFaixa[$faixa] = ($porFaixa[$faixa] ?? 0) + $b;
            $total += $b;
        }
    }
    ksort($porFaixa);

    $chances = [];
    foreach ($porFaixa as $faixa => $b) {
        $chances[$faixa] = $b / $total * 100;
    }
    return $chances;
}

/**
 * Sorteia as cartas de um pacote, como uma rifa: cada jogador tem os
 * bilhetes da faixa do over dele, e sai quem tiver o bilhete puxado.
 * O sorteado sai da rifa, entao o mesmo jogador nao vem duas vezes no
 * mesmo pacote (so se o pacote tiver mais cartas que jogadores possiveis).
 * Copia repetida entre pacotes diferentes continua valendo.
 */
function sortearCartasDoPacote(array $cartasPossiveis, int $quantidade, array $bilhetes): array
{
    $rifa = [];
    foreach ($cartasPossiveis as $carta) {
        $b = bilhetesDaCarta($carta, $bilhetes);
        if ($b > 0) {
            $rifa[] = ['carta' => $carta, 'bilhetes' => $b];
        }
    }

    $restantes = $rifa;
    $sorteadas = [];
    for ($i = 0; $i < $quantidade && $rifa; $i++) {
        if (!$restantes) {
            $restantes = $rifa;
        }
        $bilhete = random_int(1, array_sum(array_column($restantes, 'bilhetes')));
        foreach ($restantes as $chave => $item) {
            $bilhete -= $item['bilhetes'];
            if ($bilhete <= 0) {
                $sorteadas[] = $item['carta'];
                unset($restantes[$chave]);
                break;
            }
        }
    }

    return $sorteadas;
}

/* =================== VITRINE (RF6) ================================== */
try {
    $pacotes = $banco->query(
        'SELECT id_pacote, nome_pacote, custo_moedas, quantidade_jogadores
         FROM pacotes_loja ORDER BY custo_moedas, id_pacote'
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

/* Tela do pacote (aberta pelo "Comprar" ou pelo "Ver pacote", mesmo sem
   moedas): a chance de cada faixa de over, calculada na hora, e a lista dos
   jogadores que podem vir, separados por faixa (do over mais alto ao mais baixo). */
$chancesConfirm = [];
$jogadoresPorFaixa = [];
if ($pacoteConfirm) {
    $buscaCartas = $banco->prepare(
        'SELECT j.nome, j.posicao, j.raridade, j.forca_geral, t.nome_time, t.escudo
         FROM pacotes_jogadores pj
         JOIN jogadores j   ON j.id_jogador = pj.id_jogador
         JOIN times_reais t ON t.id_time_real = j.id_time_real
         WHERE pj.id_pacote = ?
         ORDER BY j.forca_geral DESC, j.nome'
    );
    $buscaCartas->execute([(int) $pacoteConfirm['id_pacote']]);
    $cartasDoPacote = $buscaCartas->fetchAll();
    $bilhetesConfirm = bilhetesDoPacote($pacoteConfirm['nome_pacote']);
    $chancesConfirm = chancesDoPacote($cartasDoPacote, $bilhetesConfirm);
    foreach ($cartasDoPacote as $carta) {
        if (bilhetesDaCarta($carta, $bilhetesConfirm) > 0) {
            $jogadoresPorFaixa[faixaDoOver((int) $carta['forca_geral'])][] = $carta;
        }
    }
    krsort($jogadoresPorFaixa);
}

/** 12.345 -> "12,3%" (abaixo de 0,1% aparece como "< 0,1%") */
function formatarPorcentagem(float $valor): string
{
    return $valor < 0.1 ? '< 0,1%' : number_format($valor, 1, ',', '') . '%';
}

/**
 * Imagem do pacote: img/pacote_N.webp, onde N e o id do pacote (1 a 10, na
 * ordem do database.sql). Sem a imagem, a tela mostra um icone padrao.
 */
function imagemDoPacote(int $idPacote): ?string
{
    $caminho = 'img/pacote_' . $idPacote . '.webp';
    return is_file(__DIR__ . '/' . $caminho) ? $caminho : null;
}

$tituloPagina  = 'Loja';
/* Voltar: da tela de um pacote volta para a vitrine; da vitrine, para o
   Meu Time, que e de onde se chega na loja. */
$mostrarVoltar = $pacoteConfirm ? 'loja.php' : 'meu_time.php';
require __DIR__ . '/php/includes/cabecalho.php';
?>

<h1>Loja de pacotes</h1>

<?php if (empty($pacotes)): ?>

    <div class="aviso aviso-erro"><?= h(msg('Msg6', 'erro')) ?></div>
    <div class="caixa-vazia">Nenhum pacote disponível. Verifique se o banco de dados foi importado.</div>

<?php else: ?>

    <p class="subtitulo subtitulo-grande">Ganhe moedas no modo <a href="meu_time.php">Meu Time</a>.</p>

    <?php if ($pacoteConfirm):
        $custo = (int) $pacoteConfirm['custo_moedas'];
        $temSaldo = $saldo >= $custo;
    ?>
        <!-- ---------- Passo 2 do RF7: conteudo do pacote e confirmacao da compra ---------- -->
        <div class="caixa" style="border-color:var(--azul)">
            <h2><?= $temSaldo ? 'Confirmar compra' : 'Conteúdo do pacote' ?></h2>
            <?php $iconeConfirmar = imagemDoPacote((int) $pacoteConfirm['id_pacote']); ?>
            <div class="confirmar-pacote">
                <?php if ($iconeConfirmar): ?>
                    <img class="pacote-imagem-confirmar" src="<?= h($iconeConfirmar) ?>" alt="">
                <?php endif; ?>
                <div>
                    <p class="texto-compra">
                        <?php if ($temSaldo): ?>
                            Você está comprando o pacote <strong><?= h($pacoteConfirm['nome_pacote']) ?></strong>
                            por <strong style="color:var(--amarelo)"><?= $custo ?> moedas</strong>.
                        <?php else: ?>
                            O pacote <strong><?= h($pacoteConfirm['nome_pacote']) ?></strong>
                            custa <strong style="color:var(--amarelo)"><?= $custo ?> moedas</strong>.
                        <?php endif; ?>
                    </p>
                    <?php if (!$temSaldo): ?>
                        <p class="subtitulo">
                            Você tem <?= $saldo ?> moedas: faltam <?= $custo - $saldo ?> para comprar.
                        </p>
                    <?php endif; ?>
                </div>
            </div>

            <?php if (!$temSaldo): ?>
                <div class="aviso aviso-erro"><?= h(msg('Msg7', 'erro')) ?></div>
                <div class="linha-botoes">
                    <a class="botao botao-cinza" href="loja.php">Voltar para a loja</a>
                </div>
            <?php else: ?>
                <form method="post" action="loja.php" class="linha-botoes">
                    <?php campoCsrf(); ?>
                    <input type="hidden" name="id_pacote" value="<?= (int) $pacoteConfirm['id_pacote'] ?>">
                    <button type="submit" class="botao botao-verde">Confirmar compra</button>
                    <a class="botao botao-cinza" href="loja.php">Cancelar</a>
                </form>
            <?php endif; ?>

            <!-- Quem pode vir neste pacote, por faixa de over -->
            <div class="conteudo-pacote">
                <h3>Jogadores que podem vir</h3>
                <?php foreach ($jogadoresPorFaixa as $faixa => $jogadores): ?>
                    <div class="faixa-pacote">
                        Over <?= h(rotuloDaFaixa($faixa)) ?>
                        <span><?= h(plural(count($jogadores), 'jogador', 'jogadores')) ?>,
                            <strong><?= h(formatarPorcentagem($chancesConfirm[$faixa] ?? 0)) ?></strong> de chance por carta</span>
                    </div>
                    <ul class="lista-pacote">
                        <?php foreach ($jogadores as $j): ?>
                            <li class="<?= h(classeRaridade($j['raridade'])) ?>">
                                <img src="<?= h(caminhoEscudo($j['escudo'])) ?>" alt="" title="<?= h($j['nome_time']) ?>"
                                     referrerpolicy="no-referrer" onerror="this.style.visibility='hidden'">
                                <span class="forca"><?= (int) $j['forca_geral'] ?></span>
                                <span class="lp-nome"><?= h($j['nome']) ?></span>
                                <span class="lp-pos"><?= h($j['posicao']) ?></span>
                            </li>
                        <?php endforeach; ?>
                    </ul>
                <?php endforeach; ?>
            </div>
        </div>
    <?php endif; ?>

    <!-- ---------- Passo 1 do RF7: vitrine e selecao ---------- -->
    <div class="grade-pacotes">
        <?php foreach ($pacotes as $p):
            $podeComprar = $saldo >= (int) $p['custo_moedas'];
            $icone = imagemDoPacote((int) $p['id_pacote']);
        ?>
            <div class="pacote">
                <?php if ($icone): ?>
                    <img class="pacote-imagem" src="<?= h($icone) ?>" alt="">
                <?php else: ?>
                    <div class="icone">&#127183;</div>
                <?php endif; ?>

                <div class="nome-pacote"><?= h($p['nome_pacote']) ?></div>
                <div class="info"><?= (int) $p['quantidade_jogadores'] ?> jogadores por pacote</div>
                <div class="custo"><?= (int) $p['custo_moedas'] ?> moedas</div>

                <?php if ($podeComprar): ?>
                    <a class="botao" href="loja.php?confirmar=<?= (int) $p['id_pacote'] ?>">Comprar</a>
                <?php else: ?>
                    <!-- sem moedas o usuario ainda pode ver o que vem no pacote -->
                    <a class="botao botao-cinza" href="loja.php?confirmar=<?= (int) $p['id_pacote'] ?>">Ver pacote</a>
                <?php endif; ?>
            </div>
        <?php endforeach; ?>
    </div>

<?php endif; ?>

<?php require __DIR__ . '/php/includes/rodape.php'; ?>

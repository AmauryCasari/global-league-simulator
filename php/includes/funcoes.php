<?php
/* =====================================================================
   FUNCOES AUXILIARES E CONSTANTES DO SISTEMA
   Aqui ficam as coisas usadas em varias telas: mensagens do TCC,
   regra de raridade, esquemas taticos, estilos de jogo e helpers.
   ===================================================================== */

require_once __DIR__ . '/conexao.php';

/* ---------------------------------------------------------------------
   MENSAGENS DO SISTEMA (Msg1 a Msg15)
   Sao EXATAMENTE as mensagens definidas no TCC.
   Cada uma tem versao de sucesso ('ok') e de erro ('erro').
   --------------------------------------------------------------------- */
const MENSAGENS = [
    'Msg1'  => ['ok' => 'Usuário cadastrado com sucesso',
                'erro' => 'E-mail já cadastrado no sistema'],
    'Msg2'  => ['ok' => 'Login efetuado com sucesso',
                'erro' => 'E-mail ou senha incorretos'],
    'Msg3'  => ['ok' => 'Tática e escalação definidas com sucesso',
                'erro' => 'Escalação incompleta ou parâmetros ausentes'],
    'Msg4'  => ['ok' => 'Histórico de partidas exibido em tela',
                'erro' => 'Nenhum histórico de partida encontrado'],
    'Msg5'  => ['ok' => 'Simulação concluída com sucesso',
                'erro' => 'Falha ao processar a simulação'],
    'Msg6'  => ['ok' => 'Vitrine de pacotes da loja exibida em tela',
                'erro' => 'Loja indisponível no momento'],
    'Msg7'  => ['ok' => 'Compra realizada com sucesso',
                'erro' => 'Saldo de moedas virtuais insuficiente'],
    'Msg8'  => ['ok' => 'Coleção de jogadores exibida em tela',
                'erro' => 'Coleção vazia'],
    'Msg9'  => ['ok' => 'Modo de jogo selecionado com sucesso',
                'erro' => 'Times pré-cadastrados indisponíveis no momento'],
    'Msg10' => ['ok' => 'Time definido com sucesso para a partida',
                'erro' => 'Erro ao carregar as equipes'],
    'Msg11' => ['ok' => 'Dados do perfil alterados com sucesso',
                'erro' => 'E-mail já em uso por outro usuário'],
    'Msg12' => ['ok' => 'Adversário de amistoso definido com sucesso',
                'erro' => 'Erro ao carregar as equipes adversárias'],
    'Msg13' => ['ok' => 'Identidade do time definida com sucesso',
                'erro' => "Ação restrita ao modo 'Meu Time'"],
    'Msg14' => ['ok' => 'Partida encontrada com sucesso',
                'erro' => 'Erro ao escolher adversário para o seu time'],
    'Msg15' => ['ok' => 'Campeonato iniciado com sucesso',
                'erro' => 'Não foi possível iniciar o campeonato'],
];

/**
 * Pega o texto de uma mensagem do TCC.
 * Exemplo: msg('Msg1', 'erro') devolve "E-mail já cadastrado no sistema".
 */
function msg(string $codigo, string $tipo = 'ok'): string
{
    return MENSAGENS[$codigo][$tipo] ?? '';
}

/* ---------------------------------------------------------------------
   MENSAGENS "FLASH": guardam um aviso na sessao para mostrar na
   proxima tela (depois de um redirecionamento).
   --------------------------------------------------------------------- */

/** Guarda a mensagem para ser exibida na proxima pagina. */
function definirAviso(string $codigo, string $tipo = 'ok'): void
{
    $_SESSION['aviso'] = ['texto' => msg($codigo, $tipo), 'tipo' => $tipo];
}

/** Guarda um texto livre (usado em validacoes simples de formulario). */
function definirAvisoTexto(string $texto, string $tipo = 'erro'): void
{
    $_SESSION['aviso'] = ['texto' => $texto, 'tipo' => $tipo];
}

/** Mostra e apaga a mensagem guardada. Chamado dentro do cabecalho. */
function exibirAviso(): void
{
    if (empty($_SESSION['aviso'])) {
        return;
    }
    $aviso = $_SESSION['aviso'];
    unset($_SESSION['aviso']);           // some depois de exibida uma vez
    $classe = ($aviso['tipo'] === 'ok') ? 'aviso-ok' : 'aviso-erro';
    echo '<div class="aviso ' . $classe . '">' . h($aviso['texto']) . '</div>';
}

/* ---------------------------------------------------------------------
   SEGURANCA (RNF01)
   --------------------------------------------------------------------- */

/**
 * Escapa texto antes de imprimir no HTML.
 * Evita que alguem cadastre um nome com <script> e quebre a pagina (XSS).
 */
function h(?string $texto): string
{
    return htmlspecialchars((string) $texto, ENT_QUOTES, 'UTF-8');
}

/**
 * Inicia a sessao com opcoes mais seguras.
 * Deve ser a PRIMEIRA coisa chamada em toda pagina.
 */
function iniciarSessao(): void
{
    if (session_status() === PHP_SESSION_ACTIVE) {
        return;
    }
    session_set_cookie_params([
        'httponly' => true,   // o cookie nao pode ser lido por JavaScript
        'samesite' => 'Lax',  // reduz risco de CSRF
        'path'     => '/',
    ]);
    session_start();
}

/**
 * Gera / devolve o token CSRF da sessao.
 * Ele e colocado escondido nos formularios e conferido no envio, para
 * garantir que o formulario saiu mesmo do nosso site.
 */
function tokenCsrf(): string
{
    if (empty($_SESSION['csrf'])) {
        $_SESSION['csrf'] = bin2hex(random_bytes(32));
    }
    return $_SESSION['csrf'];
}

/** Imprime o campo escondido com o token CSRF dentro de um <form>. */
function campoCsrf(): void
{
    echo '<input type="hidden" name="csrf" value="' . h(tokenCsrf()) . '">';
}

/** Confere o token CSRF enviado pelo formulario. */
function validarCsrf(): bool
{
    return isset($_POST['csrf'], $_SESSION['csrf'])
        && hash_equals($_SESSION['csrf'], $_POST['csrf']);
}

/** Redireciona para outra pagina e para a execucao. */
function irPara(string $pagina): void
{
    header('Location: ' . $pagina);
    exit;
}

/* ---------------------------------------------------------------------
   TEXTOS
   Pequenas ajudas para escrever frases certas na tela ("1 carta", "3
   cartas"), em vez de "carta(s)".
   --------------------------------------------------------------------- */

/** O numero seguido da palavra no singular ou no plural: "1 carta", "3 cartas". */
function plural(int $quantidade, string $singular, string $plural): string
{
    return $quantidade . ' ' . ($quantidade === 1 ? $singular : $plural);
}

/** Uma lista do jeito que se fala: ["MC", "ME", "VOL"] vira "MC, ME e VOL". */
function juntarComE(array $itens): string
{
    $itens  = array_values($itens);
    $ultimo = array_pop($itens);
    return $itens ? implode(', ', $itens) . ' e ' . $ultimo : (string) $ultimo;
}

/* ---------------------------------------------------------------------
   USUARIO LOGADO
   --------------------------------------------------------------------- */

/** Diz se existe alguem logado na sessao. */
function estaLogado(): bool
{
    return !empty($_SESSION['id_usuario']);
}

/** Devolve o id do usuario logado (ou 0). */
function idUsuario(): int
{
    return (int) ($_SESSION['id_usuario'] ?? 0);
}

/**
 * Valida o endereço de imagem digitado num formulario (foto de perfil ou
 * escudo do clube).
 * Se vazio, devolve null (sem imagem: quem chamou usa a imagem padrao).
 * Se invalido, guarda o aviso de erro e redireciona de volta para
 * $paginaVolta (mesmo padrao usado nas validacoes do TCC).
 */
function validarUrlImagem(string $valor, string $paginaVolta): ?string
{
    $valor = trim($valor);
    if ($valor === '') {
        return null;
    }
    if (!filter_var($valor, FILTER_VALIDATE_URL) || !preg_match('#^https?://#i', $valor)) {
        definirAvisoTexto('Digite um endereço de imagem válido (começando com http:// ou https://).', 'erro');
        irPara($paginaVolta);
    }
    if (mb_strlen($valor) > 255) {      // tamanho da coluna no banco: maior que isso seria cortado
        definirAvisoTexto('O endereço da imagem é muito longo (o limite é de 255 caracteres).', 'erro');
        irPara($paginaVolta);
    }
    return $valor;
}

/**
 * Caminho da foto de um usuario, pronto para usar num <img src="...">.
 * A foto e um nome de arquivo local da pasta /img ("avatar.webp", a padrao)
 * ou um endereco completo da internet ("https://..."), digitado pelo
 * usuario -- mesma ideia usada em caminhoEscudo().
 */
function caminhoFotoPerfil(?array $usuario): string
{
    $foto = trim((string) ($usuario['foto_perfil'] ?? ''));
    if ($foto === '') {
        return 'img/avatar.webp';
    }
    if (str_starts_with($foto, 'http://') || str_starts_with($foto, 'https://')) {
        return $foto;
    }
    $caminho = 'img/' . $foto;
    return is_file(__DIR__ . '/../../' . $caminho) ? $caminho : 'img/avatar.webp';
}

/** Busca no banco os dados atualizados do usuario logado. */
function usuarioAtual(): ?array
{
    if (!estaLogado()) {
        return null;
    }
    $sql = conectar()->prepare(
        'SELECT id_usuario, nome_usuario, email, foto_perfil, saldo_moedas, data_cadastro
         FROM usuario WHERE id_usuario = ?'
    );
    $sql->execute([idUsuario()]);
    $usuario = $sql->fetch();
    return $usuario ?: null;
}

/** Saldo de moedas do usuario logado. */
function saldoUsuario(): int
{
    $sql = conectar()->prepare('SELECT saldo_moedas FROM usuario WHERE id_usuario = ?');
    $sql->execute([idUsuario()]);
    return (int) $sql->fetchColumn();
}

/* ---------------------------------------------------------------------
   RARIDADE DAS CARTAS
   Regra do TCC: >=85 Lendario | 78-84 Epico | 73-77 Raro | <73 Comum,
   mais a Prime (>=96), a melhor raridade do jogo (craques historicos).
   A raridade de cada jogador e calculada pelo over no database.sql (UPDATE
   jogadores SET raridade = CASE ...); aqui ficam so as funcoes de exibicao.
   --------------------------------------------------------------------- */

/** Classe CSS que pinta a borda/selo da carta conforme a raridade. */
function classeRaridade(string $raridade): string
{
    return 'r-' . strtolower($raridade);
}

/**
 * Nome da raridade para MOSTRAR na tela, com acento. O valor guardado no banco
 * ("Lendario", "Epico") continua sem acento porque e usado nas regras do jogo
 * e nas classes de CSS (r-lendario, r-epico); so o texto exibido muda.
 */
function rotuloRaridade(string $raridade): string
{
    return ['Lendario' => 'Lendário', 'Epico' => 'Épico'][$raridade] ?? $raridade;
}

/**
 * Selo da raridade que aparece no meio da carta: a imagem
 * img/raridade_comum.webp, _raro, _epico, _lendario ou _prime. O nome da raridade
 * vai no alt e no title (aparece ao parar o mouse em cima).
 */
function seloRaridade(string $raridade): string
{
    $rotulo = rotuloRaridade($raridade);
    return '<img class="selo-raridade" src="img/raridade_' . h(strtolower($raridade)) . '.webp?v=3"'
         . ' alt="' . h($rotulo) . '" title="' . h($rotulo) . '">';
}

/**
 * Desenha a carta de um jogador (Minha Colecao e abertura de pacote), no
 * estilo das cartas de jogo: na lateral esquerda, over e sigla da posicao;
 * na direita, icone da liga e escudo do clube; no meio, o selo da raridade (que ja traz a silhueta do jogador);
 * embaixo, o nome (e, na colecao, as posicoes secundarias).
 * $carta: nome, posicao, raridade, forca_geral e, se tiver, escudo,
 *         nome_time, imagem_liga, nome_liga, quantidade_copias e
 *         posicoes_secundarias.
 * $classeExtra: classe a mais na carta (ex.: "carta-virada").
 * $dados: atributos data-* (ex.: ['posicao' => 'ATA'] vira data-posicao="ATA").
 */
function desenharCarta(array $carta, string $classeExtra = '', array $dados = [], string $rodape = ''): void
{
    $atributos = '';
    foreach ($dados as $nome => $valor) {
        $atributos .= ' data-' . h($nome) . '="' . h((string) $valor) . '"';
    }
    $copias = (int) ($carta['quantidade_copias'] ?? 1);
    ?>
    <div class="carta <?= h(classeRaridade($carta['raridade'])) ?> <?= h($classeExtra) ?>"<?= $atributos ?>>
        <div class="carta-topo">
            <div class="carta-lado">
                <div class="forca"><?= (int) $carta['forca_geral'] ?></div>
                <div class="sigla"><?= h($carta['posicao']) ?></div>
            </div>
            <div class="carta-arte"><?= seloRaridade($carta['raridade']) ?></div>
            <div class="carta-direita">
                <?php if (!empty($carta['imagem_liga'])): ?>
                    <img class="carta-liga" src="img/<?= h($carta['imagem_liga']) ?>?v=2"
                         alt="<?= h($carta['nome_liga'] ?? '') ?>" title="<?= h($carta['nome_liga'] ?? '') ?>">
                <?php endif; ?>
                <?php if (array_key_exists('escudo', $carta)): ?>
                    <img class="carta-escudo" src="<?= h(caminhoEscudo($carta['escudo'])) ?>"
                         alt="<?= h($carta['nome_time'] ?? '') ?>" title="<?= h($carta['nome_time'] ?? '') ?>"
                         referrerpolicy="no-referrer" onerror="this.style.visibility='hidden'">
                <?php endif; ?>
                <?php if ($copias > 1): ?>
                    <span class="copias" title="Cópias desta carta">x<?= $copias ?></span>
                <?php endif; ?>
            </div>
        </div>
        <div class="nome"><?= h($carta['nome']) ?></div>
        <?php if (!empty($carta['posicoes_secundarias'])): ?>
            <div class="pos-sec">Também joga de <?= h(juntarComE($carta['posicoes_secundarias'])) ?></div>
        <?php endif; ?>
        <?= $rodape /* HTML ja pronto (ex.: botao Vender da colecao) */ ?>
    </div>
    <?php
}

/** Moedas que o usuario recebe ao vender UMA carta deste over (VALOR_VENDA, em config.php). */
function valorDeVenda(int $over): int
{
    $valor = 0;
    foreach (VALOR_VENDA as $minimo => $moedas) {
        if ($over >= $minimo) {
            $valor = $moedas;
        }
    }
    return $valor;
}

/**
 * Suspensao do modo Meu Time: quem levou cartao vermelho pelo time do usuario
 * na ULTIMA partida do Meu Time fica de fora da proxima. Nao precisa de tabela:
 * a expulsao ja esta nos eventos da partida (simulacoes_partidas), e quando a
 * proxima partida e jogada ela vira a "ultima" e a suspensao acaba sozinha.
 * Devolve [id_jogador => nome].
 */
function jogadoresSuspensos(int $idUsuario): array
{
    $busca = conectar()->prepare(
        "SELECT eventos_partida FROM simulacoes_partidas
         WHERE id_usuario = ? AND modo_jogo = 'Meu Time'
         ORDER BY id_partida DESC LIMIT 1"
    );
    $busca->execute([$idUsuario]);
    $eventos = json_decode((string) $busca->fetchColumn(), true) ?: [];

    $suspensos = [];
    $idsPorNome = null;
    foreach ($eventos as $evento) {
        // no Meu Time o usuario e sempre o mandante
        if (($evento['tipo'] ?? '') !== 'vermelho' || ($evento['lado'] ?? '') !== 'mandante') {
            continue;
        }
        $id = (int) ($evento['id_jogador'] ?? 0);
        if ($id === 0) {
            // partida antiga, de antes do evento guardar o id: acha pelo nome na colecao
            if ($idsPorNome === null) {
                $idsPorNome = array_column(jogadoresDaColecao($idUsuario), 'id_jogador', 'nome');
            }
            $id = (int) ($idsPorNome[$evento['jogador'] ?? ''] ?? 0);
        }
        if ($id > 0) {
            $suspensos[$id] = $evento['jogador'];
        }
    }
    return $suspensos;
}

/**
 * Tira os suspensos da escalacao da partida: cada um da lugar ao melhor
 * reserva da colecao para aquela vaga (quem rende mais naquela posicao).
 * A escalacao salva do usuario nao muda -- a troca vale so para esta partida.
 * Devolve [titulares, trocas]; trocas = lista de ['saiu' => nome, 'entrou' => nome].
 */
function trocarSuspensos(array $titulares, array $colecao, array $suspensos): array
{
    $trocas = [];
    if (!$suspensos) {
        return [$titulares, $trocas];
    }
    $usados = array_map('intval', array_column($titulares, 'id_jogador'));

    foreach ($titulares as $indice => $titular) {
        if (!isset($suspensos[(int) $titular['id_jogador']])) {
            continue;
        }
        $vaga = $titular['vaga']['pos'] ?? $titular['posicao'];
        $melhor = null;
        $melhorForca = -1;
        foreach ($colecao as $reserva) {
            $id = (int) $reserva['id_jogador'];
            if (in_array($id, $usados, true) || isset($suspensos[$id])) {
                continue;
            }
            $forca = forcaNaPosicao((int) $reserva['forca_geral'], $reserva['posicao'], $vaga,
                                    $reserva['posicoes_secundarias'] ?? []);
            if ($forca > $melhorForca) {
                $melhor = $reserva;
                $melhorForca = $forca;
            }
        }
        if ($melhor === null) {
            continue;   // sem reserva (colecao so com os titulares): ele joga mesmo
        }
        $melhor['vaga'] = $titular['vaga'] ?? null;
        $titulares[$indice] = $melhor;
        $usados[] = (int) $melhor['id_jogador'];
        $trocas[] = ['saiu' => $titular['nome'], 'entrou' => $melhor['nome']];
    }
    return [$titulares, $trocas];
}

/** Ids dos jogadores titulares da escalacao salva do modo Meu Time. */
function titularesDoMeuTime(int $idUsuario): array
{
    $sql = conectar()->prepare(
        "SELECT te.id_jogador FROM titulares_escalacao te
         JOIN escalacoes e ON e.id_escalacao = te.id_escalacao
         WHERE e.id_usuario = ? AND e.modo_jogo = 'Meu Time'"
    );
    $sql->execute([$idUsuario]);
    return array_map('intval', $sql->fetchAll(PDO::FETCH_COLUMN));
}

/* ---------------------------------------------------------------------
   ESQUEMAS TATICOS
   Cada esquema define as 11 vagas (posicao + coordenadas x/y em % para
   desenhar o jogador no campo) e um ajuste de ataque, defesa e posse.
   Quem ganha de um lado perde do outro, para nenhum esquema ser sempre
   a melhor escolha (o 4-4-2 e a referencia, sem ajuste).
   --------------------------------------------------------------------- */
const ESQUEMAS = [
    '4-4-2' => [
        'ajuste' => ['ataque' => 0, 'defesa' => 0, 'posse' => 0],
        'vagas'  => [
            ['pos' => 'GOL', 'x' => 50, 'y' => 90],
            ['pos' => 'LE',  'x' => 14, 'y' => 73], ['pos' => 'ZAG', 'x' => 38, 'y' => 78],
            ['pos' => 'ZAG', 'x' => 62, 'y' => 78], ['pos' => 'LD',  'x' => 86, 'y' => 73],
            ['pos' => 'ME',  'x' => 14, 'y' => 50], ['pos' => 'MC',  'x' => 38, 'y' => 53],
            ['pos' => 'MC',  'x' => 62, 'y' => 53], ['pos' => 'MD',  'x' => 86, 'y' => 50],
            ['pos' => 'ATA', 'x' => 38, 'y' => 22], ['pos' => 'ATA', 'x' => 62, 'y' => 22],
        ],
    ],
    '4-3-3' => [
        'ajuste' => ['ataque' => 5, 'defesa' => -4, 'posse' => 2],
        'vagas'  => [
            ['pos' => 'GOL', 'x' => 50, 'y' => 90],
            ['pos' => 'LE',  'x' => 14, 'y' => 73], ['pos' => 'ZAG', 'x' => 38, 'y' => 78],
            ['pos' => 'ZAG', 'x' => 62, 'y' => 78], ['pos' => 'LD',  'x' => 86, 'y' => 73],
            ['pos' => 'VOL', 'x' => 50, 'y' => 62], ['pos' => 'MC',  'x' => 27, 'y' => 48],
            ['pos' => 'MC',  'x' => 73, 'y' => 48],
            ['pos' => 'PE',  'x' => 17, 'y' => 24], ['pos' => 'ATA', 'x' => 50, 'y' => 17],
            ['pos' => 'PD',  'x' => 83, 'y' => 24],
        ],
    ],
    '4-2-3-1' => [
        'ajuste' => ['ataque' => 2, 'defesa' => -3, 'posse' => 4],
        'vagas'  => [
            ['pos' => 'GOL', 'x' => 50, 'y' => 90],
            ['pos' => 'LE',  'x' => 14, 'y' => 73], ['pos' => 'ZAG', 'x' => 38, 'y' => 78],
            ['pos' => 'ZAG', 'x' => 62, 'y' => 78], ['pos' => 'LD',  'x' => 86, 'y' => 73],
            ['pos' => 'VOL', 'x' => 36, 'y' => 60], ['pos' => 'VOL', 'x' => 64, 'y' => 60],
            ['pos' => 'PE',  'x' => 17, 'y' => 40], ['pos' => 'MAT', 'x' => 50, 'y' => 42],
            ['pos' => 'PD',  'x' => 83, 'y' => 40],
            ['pos' => 'ATA', 'x' => 50, 'y' => 16],
        ],
    ],
    /* 3 zagueiros, meias abertos pelos lados (ME e MD), um volante e um
       meia por dentro e o trio de ataque do 4-3-3. Mais gente na frente que
       o 3-5-2, entao ataca mais e fica mais exposto atras. */
    '3-4-3' => [
        'ajuste' => ['ataque' => 8, 'defesa' => -6, 'posse' => 0],
        'vagas'  => [
            ['pos' => 'GOL', 'x' => 50, 'y' => 90],
            ['pos' => 'ZAG', 'x' => 30, 'y' => 73], ['pos' => 'ZAG', 'x' => 50, 'y' => 74],
            ['pos' => 'ZAG', 'x' => 70, 'y' => 73],
            ['pos' => 'ME',  'x' => 11, 'y' => 52], ['pos' => 'VOL', 'x' => 37, 'y' => 56],
            ['pos' => 'MC',  'x' => 63, 'y' => 56], ['pos' => 'MD',  'x' => 89, 'y' => 52],
            ['pos' => 'PE',  'x' => 17, 'y' => 24], ['pos' => 'ATA', 'x' => 50, 'y' => 17],
            ['pos' => 'PD',  'x' => 83, 'y' => 24],
        ],
    ],
    '3-5-2' => [
        'ajuste' => ['ataque' => 4, 'defesa' => -6, 'posse' => 6],
        'vagas'  => [
            ['pos' => 'GOL', 'x' => 50, 'y' => 90],
            ['pos' => 'ZAG', 'x' => 30, 'y' => 73], ['pos' => 'ZAG', 'x' => 50, 'y' => 74],
            ['pos' => 'ZAG', 'x' => 70, 'y' => 73],
            ['pos' => 'ME',  'x' => 11, 'y' => 55], ['pos' => 'MC',  'x' => 32, 'y' => 47],
            ['pos' => 'VOL', 'x' => 50, 'y' => 61], ['pos' => 'MC',  'x' => 68, 'y' => 47],
            ['pos' => 'MD',  'x' => 89, 'y' => 55],
            ['pos' => 'ATA', 'x' => 38, 'y' => 20], ['pos' => 'ATA', 'x' => 62, 'y' => 20],
        ],
    ],
    '5-3-2' => [
        'ajuste' => ['ataque' => -5, 'defesa' => 7, 'posse' => -4],
        'vagas'  => [
            ['pos' => 'GOL', 'x' => 50, 'y' => 90],
            ['pos' => 'LE',  'x' => 10, 'y' => 66], ['pos' => 'ZAG', 'x' => 30, 'y' => 74],
            ['pos' => 'ZAG', 'x' => 50, 'y' => 75], ['pos' => 'ZAG', 'x' => 70, 'y' => 74],
            ['pos' => 'LD',  'x' => 90, 'y' => 66],
            ['pos' => 'MC',  'x' => 28, 'y' => 46], ['pos' => 'VOL', 'x' => 50, 'y' => 57],
            ['pos' => 'MC',  'x' => 72, 'y' => 46],
            ['pos' => 'ATA', 'x' => 38, 'y' => 20], ['pos' => 'ATA', 'x' => 62, 'y' => 20],
        ],
    ],
];

/* ---------------------------------------------------------------------
   ESTILOS DE JOGO
   Ajustes percentuais aplicados na forca de ataque e defesa e na posse
   de bola (que tambem pesa nos gols: ver EFEITO_POSSE no motor.php).
   --------------------------------------------------------------------- */
const ESTILOS = [
    'Equilibrado'   => ['ataque' => 0,  'defesa' => 0,  'posse' => 0,
                        'texto' => 'Sem exageros: nem muito ofensivo, nem muito recuado.'],
    'Ofensivo'      => ['ataque' => 10, 'defesa' => -9, 'posse' => 4,
                        'texto' => 'Ataca mais e cria mais chances, mas fica exposto atrás.'],
    'Defensivo'     => ['ataque' => -8, 'defesa' => 10, 'posse' => -6,
                        'texto' => 'Prioriza não sofrer gols; cria menos chances.'],
    'Contra-Ataque' => ['ataque' => 5,  'defesa' => 5,  'posse' => -12,
                        'texto' => 'Cede a bola e explora os espaços deixados pelo adversário.'],
    'Posse de Bola' => ['ataque' => 2,  'defesa' => -9, 'posse' => 12,
                        'texto' => 'Controla o jogo com a bola no pé, mas fica exposto a contra-ataques.'],
];

/* ---------------------------------------------------------------------
   COMPATIBILIDADE DE POSICOES
   Se nao houver um jogador exato para a vaga, o sistema aceita posicoes
   parecidas (ex: um LE pode jogar de LD). A ordem indica a preferencia.
   --------------------------------------------------------------------- */
const POSICOES_COMPATIVEIS = [
    'GOL' => ['GOL'],
    'LD'  => ['LD',  'LE',  'ZAG', 'VOL'],
    'LE'  => ['LE',  'LD',  'ZAG', 'VOL'],
    'ZAG' => ['ZAG', 'VOL', 'LD',  'LE'],
    'VOL' => ['VOL', 'MC',  'ZAG'],
    'MC'  => ['MC',  'VOL', 'MAT', 'MD',  'ME'],
    'MAT' => ['MAT', 'MC',  'ATA', 'PD',  'PE'],
    'MD'  => ['MD',  'PD',  'ME',  'MC',  'LD'],
    'ME'  => ['ME',  'PE',  'MD',  'MC',  'LE'],
    'PD'  => ['PD',  'MD',  'PE',  'ATA', 'MAT'],
    'PE'  => ['PE',  'ME',  'PD',  'ATA', 'MAT'],
    'ATA' => ['ATA', 'PD',  'MAT', 'PE',  'MC'],
];

/* ---------------------------------------------------------------------
   JOGADOR FORA DE POSICAO
   Um zagueiro escalado como atacante nao rende o mesmo. Aqui esta a regra
   que desconta pontos do "over" quando o jogador nao esta na posicao dele.

   A "distancia" ate a posicao ideal e medida pela ordem da lista
   POSICOES_COMPATIVEIS acima: a primeira posicao da lista e a natural
   (desconto zero), a segunda e uma troca leve, e assim por diante.
   Quem nem aparece na lista da vaga esta claramente fora do lugar.
   --------------------------------------------------------------------- */
const PENALIDADE_POSICAO = [
    0 => 0,    // posicao natural do jogador (ex: ZAG na vaga de ZAG)
    1 => 4,    // troca leve      (ex: um LE jogando de LD)
    2 => 8,    // troca moderada  (ex: um ZAG jogando de LD)
    3 => 12,   // troca forcada   (ex: um VOL jogando de LD)
    4 => 16,   // troca muito forcada (ex: um PE jogando de MC)
];
const PENALIDADE_INCOMPATIVEL = 20;   // posicao que nem consta na lista da vaga
const PENALIDADE_GOLEIRO      = 25;   // goleiro na linha, ou jogador de linha no gol
const FORCA_MINIMA_POSICAO    = 40;   // piso: ninguem cai abaixo disso

/**
 * Devolve o "over" que o jogador realmente tem NA VAGA em que foi escalado.
 * Se ele estiver na posicao certa, o valor volta igual ao original.
 *
 * @param int    $forca          over original do jogador
 * @param string $posicaoJogador posicao natural dele (ex: 'ZAG')
 * @param string $posicaoVaga    posicao da vaga onde foi escalado (ex: 'ATA')
 */
function forcaNaPosicao(
    int $forca, string $posicaoJogador, string $posicaoVaga, array $posicoesSecundarias = []
): int {
    /* Na posicao certa (natural ou secundaria) o jogador rende o over
       total -- so quem esta escalado fora de todas elas perde pontos. */
    if ($posicaoJogador === $posicaoVaga || in_array($posicaoVaga, $posicoesSecundarias, true)) {
        return $forca;
    }

    /* Caso extremo: goleiro jogando na linha (ou o contrario). E a troca
       mais drastica possivel no futebol, entao leva o maior desconto. */
    if ($posicaoJogador === 'GOL' || $posicaoVaga === 'GOL') {
        return max(FORCA_MINIMA_POSICAO, $forca - PENALIDADE_GOLEIRO);
    }

    $compativeis = POSICOES_COMPATIVEIS[$posicaoVaga] ?? [];
    $distancia   = array_search($posicaoJogador, $compativeis, true);

    $desconto = ($distancia === false)
        ? PENALIDADE_INCOMPATIVEL
        : (PENALIDADE_POSICAO[$distancia] ?? PENALIDADE_INCOMPATIVEL);

    return max(FORCA_MINIMA_POSICAO, $forca - $desconto);
}

/**
 * Quanto o jogador PERDEU por estar fora de posicao (0 = esta no lugar
 * certo). Usado nas telas para mostrar a queda ao lado do over.
 */
function perdaPorPosicao(array $jogador): int
{
    if (empty($jogador['vaga']['pos'])) {
        return 0;
    }
    $forca = (int) $jogador['forca_geral'];
    return $forca - forcaNaPosicao(
        $forca, $jogador['posicao'], $jogador['vaga']['pos'], $jogador['posicoes_secundarias'] ?? []
    );
}

/**
 * Monta o pedacinho de HTML com o over de um titular, para as listas de
 * escalacao. Quem esta fora de posicao aparece com o valor JA descontado
 * e o quanto caiu, para o usuario entender o motivo da queda.
 */
function htmlForcaTitular(array $jogador): string
{
    $original = (int) $jogador['forca_geral'];
    $perda    = perdaPorPosicao($jogador);

    if ($perda === 0) {
        return (string) $original;
    }

    $explicacao = $jogador['nome'] . ' é ' . nomePosicao($jogador['posicao'])
                . ' e está escalado como ' . nomePosicao($jogador['vaga']['pos'])
                . ' (over ' . $original . ' cai para ' . ($original - $perda) . ')';

    return '<span class="forca-caiu" title="' . h($explicacao) . '">'
         . ($original - $perda)
         . ' <small class="forca-queda">&minus;' . $perda . '</small></span>';
}

/**
 * Cola em cada titular a vaga que ele ocupa no esquema tatico.
 *
 * A escalacao salva no banco nao guarda a vaga de cada jogador: ela guarda
 * os 11 titulares NA ORDEM das vagas. Entao o 1o titular ocupa a 1a vaga
 * do esquema, o 2o a 2a, e assim por diante. E isso que esta funcao faz --
 * sem ela, o sistema nao teria como saber que alguem esta fora de posicao.
 */
function anexarVagas(array $titulares, string $esquema): array
{
    $vagas = ESQUEMAS[$esquema]['vagas'] ?? ESQUEMAS['4-4-2']['vagas'];

    foreach ($titulares as $indice => $jogador) {
        if (isset($vagas[$indice])) {
            $titulares[$indice]['vaga'] = $vagas[$indice];
        }
    }
    return $titulares;
}

/** Nome por extenso da posicao (usado nas telas). */
function nomePosicao(string $sigla): string
{
    $nomes = [
        'GOL' => 'Goleiro',   'LD'  => 'Lateral Direito', 'ZAG' => 'Zagueiro',
        'LE'  => 'Lateral Esquerdo', 'VOL' => 'Volante',  'MC'  => 'Meia Central', 'MAT' => 'Meia Atacante',
        'MD'  => 'Meia Direita',     'ME'  => 'Meia Esquerda',
        'PD'  => 'Ponta Direita',    'PE'  => 'Ponta Esquerda', 'ATA' => 'Atacante',
    ];
    return $nomes[$sigla] ?? $sigla;
}

/**
 * Encurta o nome do jogador para caber embaixo da camisa, nos campinhos: so
 * o primeiro nome vira inicial. Ex.: "Gabriel Magalhaes" -> "G. Magalhaes".
 * (O campo clicavel faz a mesma coisa em JavaScript: nomeCurto(), em
 * js/gerenciar_time.js.)
 */
function nomeCurtoDoJogador(string $nome): string
{
    $partes = preg_split('/\s+/u', trim($nome));
    if (count($partes) === 1) {
        return $partes[0];
    }
    return mb_substr($partes[0], 0, 1) . '. ' . end($partes);
}

/* ---------------------------------------------------------------------
   MONTAGEM AUTOMATICA DE ESCALACAO
   Recebe uma lista de jogadores e um esquema tatico, e escolhe os 11
   titulares e a vaga de cada um olhando o time INTEIRO de uma vez.

   Antes as vagas eram preenchidas uma por uma, na ordem do campo, e cada
   vaga pegava o melhor jogador livre. Isso errava quando um craque servia
   em duas vagas: no 4-2-3-1 do Bayern, o Kane (ATA que tambem joga de MAT)
   ficava com a vaga de MAT, que vem antes, e o ATA sobrava para o Gnabry
   (83), deixando o Musiala (86) no banco.

   Agora cada combinacao jogador x vaga ganha uma nota, com a mesma regra
   de melhorEsquemaDoElenco():
       over que ele rende na vaga (ja com o desconto de fora de posicao)
     + 0,25 se a vaga e a posicao natural dele
     - 1,00 se ele perde over por estar fora de posicao
   e o sistema escolhe a distribuicao com a MAIOR soma de notas (o
   "problema da designacao", resolvido pelo metodo hungaro). Goleiro so vai
   para a linha (e jogador de linha so vai para o gol) se nao houver outro.
   --------------------------------------------------------------------- */
const NOTA_ESCALACAO_ESCALA       = 100;    // notas em centesimos, para fazer a conta so com inteiros
const NOTA_ESCALACAO_NATURAL      = 25;     // +0,25 na posicao natural
const NOTA_ESCALACAO_FORA         = 100;    // -1,00 para quem perde over
const NOTA_ESCALACAO_GOLEIRO_TROCADO = 1000000;   // ultimo recurso: goleiro na linha ou linha no gol

function notaNaVaga(array $jogador, string $posicaoVaga): int
{
    $forca  = (int) $jogador['forca_geral'];
    $rende  = forcaNaPosicao($forca, $jogador['posicao'], $posicaoVaga, $jogador['posicoes_secundarias'] ?? []);
    $nota   = $rende * NOTA_ESCALACAO_ESCALA;
    if ($jogador['posicao'] === $posicaoVaga) $nota += NOTA_ESCALACAO_NATURAL;
    if ($rende < $forca)                      $nota -= NOTA_ESCALACAO_FORA;
    if (($jogador['posicao'] === 'GOL') !== ($posicaoVaga === 'GOL')) $nota -= NOTA_ESCALACAO_GOLEIRO_TROCADO;
    return $nota;
}

function montarEscalacaoAutomatica(array $jogadores, string $esquema): array
{
    $vagas = ESQUEMAS[$esquema]['vagas'];
    if (!$jogadores) {
        return [];
    }

    // Do mais forte para o mais fraco (e pelo id nos empates): a resposta sai
    // sempre a mesma, venha a lista na ordem que vier
    usort($jogadores, fn($a, $b) =>
        ((int) $b['forca_geral'] <=> (int) $a['forca_geral']) ?: ((int) $a['id_jogador'] <=> (int) $b['id_jogador'])
    );

    // custo = -nota (o metodo hungaro procura o MENOR custo total)
    $custo = [];
    foreach ($vagas as $v => $vaga) {
        foreach ($jogadores as $j => $jogador) {
            $custo[$v][$j] = -notaNaVaga($jogador, $vaga['pos']);
        }
    }

    // O metodo precisa de linhas <= colunas: com elenco curto (menos de 11
    // jogadores), as linhas passam a ser os jogadores e as colunas as vagas
    $elencoCurto = count($jogadores) < count($vagas);
    if ($elencoCurto) {
        $transposta = [];
        foreach ($custo as $v => $linha) foreach ($linha as $j => $c) $transposta[$j][$v] = $c;
        $custo = $transposta;
    }

    $escalacao = [];
    foreach (designacaoDeMenorCusto($custo) as $linha => $coluna) {
        [$v, $j] = $elencoCurto ? [$coluna, $linha] : [$linha, $coluna];
        // goleiro nunca vai para a linha: sem jogador de linha sobrando, a vaga fica livre
        if ($jogadores[$j]['posicao'] === 'GOL' && $vagas[$v]['pos'] !== 'GOL') continue;
        $escalacao[$v] = $jogadores[$j] + ['vaga' => $vagas[$v]];
    }
    ksort($escalacao);
    return $escalacao;
}

/**
 * Metodo hungaro (problema da designacao): recebe uma matriz de custos com
 * N linhas e M colunas (N <= M) e devolve [linha => coluna] ligando cada
 * linha a uma coluna diferente, com a menor soma de custos possivel.
 * Roda em O(N^2 * M): com 11 vagas, e instantaneo mesmo para centenas de cartas.
 */
function designacaoDeMenorCusto(array $custo): array
{
    $linhas  = array_keys($custo);
    $colunas = array_keys(reset($custo));
    $n = count($linhas);
    $m = count($colunas);
    $a = [];                                            // matriz 1-indexada, como no metodo
    foreach ($linhas as $i => $l) foreach ($colunas as $j => $c) $a[$i + 1][$j + 1] = $custo[$l][$c];

    $u = array_fill(0, $n + 1, 0);
    $v = array_fill(0, $m + 1, 0);
    $p = array_fill(0, $m + 1, 0);                      // p[coluna] = linha ligada a ela
    $caminho = array_fill(0, $m + 1, 0);
    for ($i = 1; $i <= $n; $i++) {
        $p[0] = $i;
        $j0 = 0;
        $minimo = array_fill(0, $m + 1, PHP_INT_MAX);
        $usada  = array_fill(0, $m + 1, false);
        do {
            $usada[$j0] = true;
            $i0 = $p[$j0];
            $delta = PHP_INT_MAX;
            $j1 = 0;
            for ($j = 1; $j <= $m; $j++) {
                if ($usada[$j]) continue;
                $atual = $a[$i0][$j] - $u[$i0] - $v[$j];
                if ($atual < $minimo[$j]) { $minimo[$j] = $atual; $caminho[$j] = $j0; }
                if ($minimo[$j] < $delta) { $delta = $minimo[$j]; $j1 = $j; }
            }
            for ($j = 0; $j <= $m; $j++) {
                if ($usada[$j]) { $u[$p[$j]] += $delta; $v[$j] -= $delta; }
                else            { $minimo[$j] -= $delta; }
            }
            $j0 = $j1;
        } while ($p[$j0] !== 0);
        do {
            $j1 = $caminho[$j0];
            $p[$j0] = $p[$j1];
            $j0 = $j1;
        } while ($j0 !== 0);
    }

    $resultado = [];
    for ($j = 1; $j <= $m; $j++) {
        if ($p[$j] !== 0) $resultado[$linhas[$p[$j] - 1]] = $colunas[$j - 1];
    }
    return $resultado;
}

/* ---------------------------------------------------------------------
   MELHOR ESQUEMA PARA UM ELENCO
   Testa os seis esquemas do jogo e devolve o que melhor encaixa no elenco.
   Cada esquema ganha uma nota, a partir da escalacao automatica dele:
       media do over dos 11 titulares (ja com o desconto de quem joga fora
       de posicao)
     + 0,25 por titular jogando na posicao natural
     - 1,00 por titular que perde over por estar fora de posicao.
   As notas ficam bem proximas (os elencos sao equilibrados), entao todo
   esquema a menos de 0,2 da melhor nota entra no empate, e o desempate
   segue a ordem dos esquemas mais comuns (4-3-3, 4-2-3-1, 4-4-2, 3-5-2, 3-4-3,
   5-3-2). Assim a defesa de 3 ou de 5 so vence quando encaixa de verdade.
   O ajuste tatico de cada esquema (ex.: o 5-3-2 da +8% de defesa) nao entra
   na conta: ele e uma escolha de estilo, nao de encaixe do elenco.

   @param array $elenco jogadores com id_jogador, nome, posicao, forca_geral e
                        (opcional) posicoes_secundarias
   @return string       nome do esquema, ex.: "4-2-3-1"
   --------------------------------------------------------------------- */
function melhorEsquemaDoElenco(array $elenco): string
{
    $ordem = ['4-3-3', '4-2-3-1', '4-4-2', '3-5-2', '3-4-3', '5-3-2'];
    $notas = [];

    /* Quem tem o mesmo over pode entrar em qualquer ordem na escalacao
       automatica, e como as notas dos esquemas ficam bem proximas isso
       poderia mudar o resultado. Ordenar por over e depois por nome deixa a
       resposta sempre a mesma, venha o elenco na ordem que vier. */
    usort($elenco, fn($a, $b) =>
        ((int) $b['forca_geral'] <=> (int) $a['forca_geral']) ?: strcmp($a['nome'], $b['nome'])
    );

    foreach ($ordem as $esquema) {
        $titulares = array_values(montarEscalacaoAutomatica($elenco, $esquema));
        if (count($titulares) < 11) {
            continue;                       // elenco curto demais para este esquema
        }

        $soma = 0;
        $naturais = 0;
        $perdem = 0;
        foreach ($titulares as $jogador) {
            $vaga  = $jogador['vaga']['pos'];
            $forca = forcaNaPosicao(
                (int) $jogador['forca_geral'], $jogador['posicao'], $vaga,
                $jogador['posicoes_secundarias'] ?? []
            );
            $soma += $forca;
            if ($jogador['posicao'] === $vaga)           { $naturais++; }
            if ($forca < (int) $jogador['forca_geral'])  { $perdem++; }
        }

        $notas[$esquema] = $soma / 11 + 0.25 * $naturais - 1.0 * $perdem;
    }

    if (!$notas) {
        return '4-3-3';
    }

    $melhor = max($notas);
    foreach ($ordem as $esquema) {
        if (isset($notas[$esquema]) && $notas[$esquema] >= $melhor - 0.2) {
            return $esquema;
        }
    }
    return '4-3-3';
}

/* ---------------------------------------------------------------------
   POSICOES SECUNDARIAS
   Pedaco de SQL reaproveitado em toda consulta que busca jogadores: junta
   as posicoes secundarias de cada um numa string "LD,MC" (ou null se nao
   tiver nenhuma). comPosicoesSecundarias() desfaz essa string num array,
   no formato que forcaNaPosicao() e montarEscalacaoAutomatica() esperam.
   --------------------------------------------------------------------- */
const SQL_POSICOES_SECUNDARIAS = "(SELECT GROUP_CONCAT(ps.posicao ORDER BY ps.posicao SEPARATOR ',')
     FROM jogador_posicoes_secundarias ps WHERE ps.id_jogador = j.id_jogador) AS posicoes_secundarias";

function comPosicoesSecundarias(array $jogadores): array
{
    foreach ($jogadores as &$jogador) {
        $jogador['posicoes_secundarias'] = !empty($jogador['posicoes_secundarias'])
            ? explode(',', $jogador['posicoes_secundarias'])
            : [];
    }
    unset($jogador);
    return $jogadores;
}

/** Busca todos os jogadores de um time real. */
function jogadoresDoTime(int $idTimeReal): array
{
    $sql = conectar()->prepare(
        'SELECT j.id_jogador, j.id_time_real, j.nome, j.posicao, j.raridade, j.forca_geral,
                ' . SQL_POSICOES_SECUNDARIAS . '
         FROM jogadores j WHERE j.id_time_real = ? ORDER BY j.forca_geral DESC'
    );
    $sql->execute([$idTimeReal]);
    return comPosicoesSecundarias($sql->fetchAll());
}

/**
 * Coloca o elenco inicial ("Base Global") na colecao do usuario.
 *
 * Sem isso, quem acabou de se cadastrar tem a colecao vazia e nao
 * consegue escalar 11 jogadores no modo "Meu Time" -- teria que comprar
 * pacotes antes de jogar a primeira partida.
 *
 * Usa INSERT IGNORE por causa da chave unica (usuario + jogador): se a
 * funcao for chamada duas vezes para o mesmo usuario, as cartas que ele
 * ja tem sao simplesmente puladas, sem erro e sem duplicar.
 *
 * @return int quantas cartas foram entregues
 */
function darElencoInicial(int $idUsuario): int
{
    $sql = conectar()->prepare(
        'INSERT IGNORE INTO colecao_usuario (id_usuario, id_jogador, quantidade_copias)
         SELECT ?, j.id_jogador, 1
         FROM jogadores j
         JOIN times_reais t ON t.id_time_real = j.id_time_real
         WHERE t.disponivel_mundo = 0'
    );
    $sql->execute([$idUsuario]);
    return $sql->rowCount();
}

/** Busca os jogadores que o usuario tem na colecao. */
function jogadoresDaColecao(int $idUsuario): array
{
    $sql = conectar()->prepare(
        'SELECT j.id_jogador, j.id_time_real, j.nome, j.posicao, j.raridade,
                j.forca_geral, c.quantidade_copias, t.nome_time, t.escudo,
                l.nome_liga, l.imagem AS imagem_liga,
                ' . SQL_POSICOES_SECUNDARIAS . '
         FROM colecao_usuario c
         JOIN jogadores j    ON j.id_jogador   = c.id_jogador
         JOIN times_reais t  ON t.id_time_real = j.id_time_real
         LEFT JOIN ligas l   ON l.id_liga      = t.id_liga
         WHERE c.id_usuario = ?
         ORDER BY j.forca_geral DESC'
    );
    $sql->execute([$idUsuario]);
    return comPosicoesSecundarias($sql->fetchAll());
}

/**
 * Media de forca de uma lista de jogadores (usada como nivel do time).
 *
 * Se a lista ja vier com a vaga de cada jogador (ver anexarVagas), a conta
 * usa a forca JA DESCONTADA de quem esta fora de posicao. Assim o "nivel
 * do time" reflete a escalacao de verdade, e nao so o over no papel.
 */
function mediaForca(array $jogadores): int
{
    if (empty($jogadores)) return 0;

    $soma = 0;
    foreach ($jogadores as $j) {
        $forca = (int) $j['forca_geral'];
        if (!empty($j['vaga']['pos'])) {
            $forca = forcaNaPosicao($forca, $j['posicao'], $j['vaga']['pos'], $j['posicoes_secundarias'] ?? []);
        }
        $soma += $forca;
    }
    return (int) round($soma / count($jogadores));
}

/**
 * Monta o caminho da imagem do escudo.
 * Times reais guardam um arquivo da pasta /img ("escudos/milan.webp"). O
 * clube criado pelo usuario pode guardar um endereco completo da internet
 * ("https://..."), digitado na tela de criacao do time.
 */
function caminhoEscudo(?string $valor): string
{
    $valor = trim((string) $valor);
    if ($valor === '') {
        return 'img/escudo_padrao.webp';
    }
    if (str_starts_with($valor, 'http://') || str_starts_with($valor, 'https://')) {
        return $valor;
    }
    return 'img/' . $valor;
}

/** Busca o clube criado pelo usuario no modo Meu Time (ou null). */
function timeDoUsuario(int $idUsuario): ?array
{
    $sql = conectar()->prepare('SELECT * FROM time_usuario WHERE id_usuario = ?');
    $sql->execute([$idUsuario]);
    $time = $sql->fetch();
    return $time ?: null;
}

/* ---------------------------------------------------------------------
   SALVAR E CARREGAR A TATICA (RF3)
   --------------------------------------------------------------------- */

/**
 * Salva (ou atualiza) a escalacao do usuario para um modo de jogo.
 * Grava a tatica em "escalacoes" e os 11 titulares em
 * "titulares_escalacao".
 *
 * Tudo dentro de uma transacao (RNF03): ou salva a tatica E os titulares,
 * ou nao salva nada -- nunca fica uma escalacao pela metade.
 *
 * @param array $idsTitulares lista com os ids dos jogadores titulares
 */
function salvarEscalacao(int $idUsuario, string $modoJogo, string $esquema,
                         string $estilo, array $idsTitulares): int
{
    $banco = conectar();

    try {
        $banco->beginTransaction();

        // Ja existe uma escalacao desse usuario para esse modo?
        $procura = $banco->prepare(
            'SELECT id_escalacao FROM escalacoes WHERE id_usuario = ? AND modo_jogo = ?'
        );
        $procura->execute([$idUsuario, $modoJogo]);
        $idEscalacao = $procura->fetchColumn();

        if ($idEscalacao) {
            // Ja existe: atualiza a tatica e apaga os titulares antigos
            $idEscalacao = (int) $idEscalacao;

            $atualiza = $banco->prepare(
                'UPDATE escalacoes SET esquema_tatico = ?, estilo_jogo = ? WHERE id_escalacao = ?'
            );
            $atualiza->execute([$esquema, $estilo, $idEscalacao]);

            $limpa = $banco->prepare('DELETE FROM titulares_escalacao WHERE id_escalacao = ?');
            $limpa->execute([$idEscalacao]);
        } else {
            // Ainda nao existe: cria
            $cria = $banco->prepare(
                'INSERT INTO escalacoes (id_usuario, esquema_tatico, estilo_jogo, modo_jogo)
                 VALUES (?, ?, ?, ?)'
            );
            $cria->execute([$idUsuario, $esquema, $estilo, $modoJogo]);
            $idEscalacao = (int) $banco->lastInsertId();
        }

        // Grava os titulares
        $insereTitular = $banco->prepare(
            'INSERT INTO titulares_escalacao (id_escalacao, id_jogador) VALUES (?, ?)'
        );
        foreach ($idsTitulares as $idJogador) {
            $insereTitular->execute([$idEscalacao, (int) $idJogador]);
        }

        $banco->commit();
    } catch (PDOException $e) {
        if ($banco->inTransaction()) {
            $banco->rollBack();
        }
        error_log('Erro ao salvar escalacao: ' . $e->getMessage());
        throw $e;
    }

    return $idEscalacao;
}

/**
 * Carrega a tatica salva do usuario para um modo de jogo.
 * Devolve ['esquema_tatico'=>..., 'estilo_jogo'=>..., 'titulares'=>[...]]
 * ou null se ainda nao existir.
 */
function carregarEscalacao(int $idUsuario, string $modoJogo): ?array
{
    $banco = conectar();

    $procura = $banco->prepare(
        'SELECT id_escalacao, esquema_tatico, estilo_jogo
         FROM escalacoes WHERE id_usuario = ? AND modo_jogo = ?'
    );
    $procura->execute([$idUsuario, $modoJogo]);
    $escalacao = $procura->fetch();

    if (!$escalacao) {
        return null;
    }

    $titulares = $banco->prepare(
        'SELECT j.id_jogador, j.id_time_real, j.nome, j.posicao, j.raridade, j.forca_geral,
                ' . SQL_POSICOES_SECUNDARIAS . '
         FROM titulares_escalacao t
         JOIN jogadores j ON j.id_jogador = t.id_jogador
         WHERE t.id_escalacao = ?
         ORDER BY t.id_titular'
    );
    $titulares->execute([(int) $escalacao['id_escalacao']]);

    $escalacao['titulares'] = comPosicoesSecundarias($titulares->fetchAll());
    return $escalacao;
}

/**
 * Titulares que o usuario confirmou para o Modo Mundo, ja com a vaga de
 * cada um colada (ver anexarVagas).
 *
 * Devolve null quando a escalacao salva nao serve mais para a tela atual,
 * e nesse caso quem chamou escala automaticamente. Isso acontece quando:
 *   - o usuario ainda nao confirmou nenhuma escalacao no Modo Mundo;
 *   - ele trocou o esquema tatico (as vagas viraram outras);
 *   - ele trocou de time, e os titulares salvos sao do time anterior.
 *
 * @param array $elenco jogadores do time real escolhido agora
 */
function titularesSalvosDoMundo(int $idUsuario, array $elenco, string $esquema): ?array
{
    $salva = carregarEscalacao($idUsuario, 'Mundo');

    if (!$salva
        || $salva['esquema_tatico'] !== $esquema
        || count($salva['titulares']) !== 11) {
        return null;
    }

    $idsDoElenco = array_map('intval', array_column($elenco, 'id_jogador'));
    $idsSalvos   = array_map('intval', array_column($salva['titulares'], 'id_jogador'));

    // 11 jogadores diferentes e todos do elenco do time escolhido agora
    if (count(array_unique($idsSalvos)) !== 11
        || count(array_diff($idsSalvos, $idsDoElenco)) > 0) {
        return null;
    }

    return anexarVagas($salva['titulares'], $esquema);
}

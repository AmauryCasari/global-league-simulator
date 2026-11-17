<?php
/* =====================================================================
   CAMPEONATO DO MODO MEU TIME - RF15
   ---------------------------------------------------------------------
   O clube do usuario enfrenta 7 clubes do Modo Mundo em pontos corridos:
   todos contra todos, uma vez, em 7 rodadas. Vitoria vale 3 pontos,
   empate 1 e derrota 0.

   COMO FUNCIONA:
   1) Ao comecar, o sistema sorteia os 7 rivais entre os clubes com a
      forca mais parecida com a do time do usuario e ja cria TODOS os
      jogos do campeonato (tabela campeonato_jogos), pelo metodo do
      circulo, que garante que cada clube enfrente todos os outros.
   2) A cada rodada, o jogo do usuario passa pelas telas de sempre
      (formacoes -> partida). Quando ele e simulado, os outros 3 jogos da
      rodada sao simulados pelo motor na mesma hora, e o campeonato vai
      para a rodada seguinte.
   3) A classificacao nao fica gravada: ela e calculada a partir dos
      placares, assim nunca fica diferente dos jogos.
   4) Na ultima rodada o campeonato termina e os tres primeiros recebem
      um premio em moedas (alem das moedas de cada partida).
   ===================================================================== */

require_once __DIR__ . '/funcoes.php';
require_once __DIR__ . '/../simulacao/motor.php';

/** Campeonato em andamento do usuario, ou null se nao houver nenhum. */
function campeonatoEmAndamento(int $idUsuario): ?array
{
    $sql = conectar()->prepare(
        "SELECT * FROM campeonatos WHERE id_usuario = ? AND situacao = 'Em andamento'
         ORDER BY id_campeonato DESC LIMIT 1"
    );
    $sql->execute([$idUsuario]);
    return $sql->fetch() ?: null;
}

/** Campeonatos ja terminados, do mais recente para o mais antigo. */
function campeonatosFinalizados(int $idUsuario): array
{
    $sql = conectar()->prepare(
        "SELECT * FROM campeonatos WHERE id_usuario = ? AND situacao = 'Finalizado'
         ORDER BY id_campeonato DESC"
    );
    $sql->execute([$idUsuario]);
    return $sql->fetchAll();
}

/** Premio em moedas pela colocacao final do usuario. */
function premioDoCampeonato(int $posicao): int
{
    return match ($posicao) {
        1       => PREMIO_CAMPEAO,
        2       => PREMIO_VICE,
        3       => PREMIO_TERCEIRO,
        default => 0,
    };
}

/**
 * Monta os jogos de "todos contra todos" pelo METODO DO CIRCULO.
 * Com N times (N par) sao N-1 rodadas de N/2 jogos. O primeiro time da
 * lista (o clube do usuario) fica parado e os outros giram uma posicao a
 * cada rodada, como num circulo: assim cada time enfrenta todos os outros
 * exatamente uma vez. O usuario joga sempre em casa; nos outros jogos o
 * mando se alterna de uma rodada para a outra.
 *
 * @param array $times ids dos times, com null (o clube do usuario) primeiro
 * @return array [rodada => [[mandante, visitante], ...]]
 */
function tabelaDeJogos(array $times): array
{
    $n = count($times);
    $rodadas = [];

    for ($rodada = 1; $rodada < $n; $rodada++) {
        $jogos = [];
        for ($i = 0; $i < $n / 2; $i++) {
            $a = $times[$i];
            $b = $times[$n - 1 - $i];
            $jogos[] = ($i === 0 || $rodada % 2 === 1) ? [$a, $b] : [$b, $a];
        }
        $rodadas[$rodada] = $jogos;

        // gira todo mundo uma posicao, menos o primeiro
        $primeiro = array_shift($times);
        array_unshift($times, array_pop($times));
        array_unshift($times, $primeiro);
    }
    return $rodadas;
}

/**
 * Comeca um campeonato novo: sorteia os rivais e cria todos os jogos.
 *
 * @param int $forcaUsuario forca media dos 11 titulares do usuario
 * @return int id do campeonato criado
 */
function iniciarCampeonato(int $idUsuario, int $forcaUsuario): int
{
    $banco = conectar();

    /* Rivais: clubes do Modo Mundo (selecao e Times Especiais ficam de fora), ordenados pela
       diferenca de forca em relacao ao usuario. Dos 10 mais parecidos,
       7 sao sorteados: o campeonato fica equilibrado, mas nunca igual. */
    $clubes = $banco->query(
        "SELECT t.id_time_real, t.nivel_forca FROM times_reais t
         LEFT JOIN ligas l ON l.id_liga = t.id_liga
         WHERE t.tipo = 'Clube' AND t.disponivel_mundo = 1
           AND COALESCE(l.nome_liga, '') <> 'Times Especiais'"
    )->fetchAll();

    if (count($clubes) < CAMPEONATO_RIVAIS || (CAMPEONATO_RIVAIS + 1) % 2 !== 0) {
        throw new RuntimeException('Clubes insuficientes para o campeonato');
    }

    usort($clubes, fn($a, $b) =>
        abs((int) $a['nivel_forca'] - $forcaUsuario) <=> abs((int) $b['nivel_forca'] - $forcaUsuario));
    $candidatos = array_slice($clubes, 0, max(CAMPEONATO_RIVAIS, CAMPEONATO_CANDIDATOS));
    shuffle($candidatos);
    $rivais = array_map(fn($c) => (int) $c['id_time_real'], array_slice($candidatos, 0, CAMPEONATO_RIVAIS));

    $rodadas = tabelaDeJogos(array_merge([null], $rivais));

    $banco->beginTransaction();
    try {
        /* Trava a linha do usuario ate o fim da transacao: dois pedidos de
           "Comecar campeonato" chegando juntos (duas abas) passam um de cada
           vez, e o segundo ja encontra o campeonato criado pelo primeiro. */
        $banco->prepare('SELECT id_usuario FROM usuario WHERE id_usuario = ? FOR UPDATE')
              ->execute([$idUsuario]);

        $ativo = $banco->prepare(
            "SELECT COUNT(*) FROM campeonatos WHERE id_usuario = ? AND situacao = 'Em andamento'"
        );
        $ativo->execute([$idUsuario]);
        if ((int) $ativo->fetchColumn() > 0) {
            throw new RuntimeException('O usuario ja tem um campeonato em andamento');
        }

        $conta = $banco->prepare('SELECT COUNT(*) FROM campeonatos WHERE id_usuario = ?');
        $conta->execute([$idUsuario]);
        $numero = (int) $conta->fetchColumn() + 1;

        $novo = $banco->prepare(
            "INSERT INTO campeonatos (id_usuario, numero, total_rodadas, rodada_atual, situacao, data_inicio)
             VALUES (?, ?, ?, 1, 'Em andamento', ?)"
        );
        $novo->execute([$idUsuario, $numero, count($rodadas), date('Y-m-d H:i:s')]);
        $idCampeonato = (int) $banco->lastInsertId();

        $jogo = $banco->prepare(
            'INSERT INTO campeonato_jogos (id_campeonato, rodada, id_mandante, id_visitante)
             VALUES (?, ?, ?, ?)'
        );
        foreach ($rodadas as $rodada => $jogos) {
            foreach ($jogos as [$mandante, $visitante]) {
                $jogo->execute([$idCampeonato, $rodada, $mandante, $visitante]);
            }
        }

        $banco->commit();
        return $idCampeonato;
    } catch (Throwable $e) {
        if ($banco->inTransaction()) {
            $banco->rollBack();
        }
        throw $e;
    }
}

/**
 * Jogos de uma rodada, com nome e escudo dos times. O jogo do usuario
 * (mandante NULL) vem primeiro.
 */
function jogosDaRodada(int $idCampeonato, int $rodada): array
{
    $sql = conectar()->prepare(
        'SELECT j.*, m.nome_time AS nome_mandante, m.escudo AS escudo_mandante,
                v.nome_time AS nome_visitante, v.escudo AS escudo_visitante
         FROM campeonato_jogos j
         LEFT JOIN times_reais m ON m.id_time_real = j.id_mandante
         JOIN times_reais v      ON v.id_time_real = j.id_visitante
         WHERE j.id_campeonato = ? AND j.rodada = ?
         ORDER BY (j.id_mandante IS NOT NULL), j.id_jogo'
    );
    $sql->execute([$idCampeonato, $rodada]);
    return $sql->fetchAll();
}

/** O jogo do usuario numa rodada (com nome e escudo do adversario). */
function jogoDoUsuario(int $idCampeonato, int $rodada): ?array
{
    foreach (jogosDaRodada($idCampeonato, $rodada) as $jogo) {
        if ($jogo['id_mandante'] === null) {
            return $jogo;
        }
    }
    return null;
}

/**
 * Classificacao calculada a partir dos placares ja disputados.
 * Criterios: pontos, vitorias, saldo de gols, gols marcados e nome.
 *
 * @param array|null $clube clube do usuario (nome e escudo), so para exibir
 * @return array linhas ja ordenadas, com 'posicao'
 */
function classificacao(int $idCampeonato, ?array $clube = null): array
{
    $sql = conectar()->prepare(
        'SELECT j.*, m.nome_time AS nome_mandante, m.escudo AS escudo_mandante,
                v.nome_time AS nome_visitante, v.escudo AS escudo_visitante
         FROM campeonato_jogos j
         LEFT JOIN times_reais m ON m.id_time_real = j.id_mandante
         JOIN times_reais v      ON v.id_time_real = j.id_visitante
         WHERE j.id_campeonato = ?'
    );
    $sql->execute([$idCampeonato]);

    $linhas = [];
    $linhaVazia = fn(?int $id, string $nome, string $escudo) => [
        'id_time_real' => $id, 'usuario' => $id === null, 'nome' => $nome, 'escudo' => $escudo,
        'pontos' => 0, 'jogos' => 0, 'vitorias' => 0, 'empates' => 0, 'derrotas' => 0,
        'gols_pro' => 0, 'gols_contra' => 0, 'saldo' => 0,
    ];

    foreach ($sql->fetchAll() as $jogo) {
        $lados = [
            ['id' => $jogo['id_mandante'] === null ? null : (int) $jogo['id_mandante'],
             'nome' => $jogo['nome_mandante'] ?? ($clube['nome_time'] ?? 'Seu clube'),
             'escudo' => $jogo['escudo_mandante'] ?? ($clube['escudo'] ?? 'escudo_padrao.webp'),
             'feitos' => $jogo['gols_mandante'], 'sofridos' => $jogo['gols_visitante']],
            ['id' => (int) $jogo['id_visitante'],
             'nome' => $jogo['nome_visitante'], 'escudo' => $jogo['escudo_visitante'],
             'feitos' => $jogo['gols_visitante'], 'sofridos' => $jogo['gols_mandante']],
        ];

        foreach ($lados as $lado) {
            $chave = $lado['id'] === null ? 'usuario' : 'time' . $lado['id'];
            $linhas[$chave] ??= $linhaVazia($lado['id'], $lado['nome'], $lado['escudo']);

            if ($jogo['gols_mandante'] === null) {
                continue;                       // jogo ainda nao disputado
            }
            $feitos   = (int) $lado['feitos'];
            $sofridos = (int) $lado['sofridos'];
            $l = &$linhas[$chave];
            $l['jogos']++;
            $l['gols_pro']    += $feitos;
            $l['gols_contra'] += $sofridos;
            $l['saldo']        = $l['gols_pro'] - $l['gols_contra'];
            if     ($feitos >  $sofridos) { $l['vitorias']++; $l['pontos'] += 3; }
            elseif ($feitos === $sofridos) { $l['empates']++;  $l['pontos'] += 1; }
            else                           { $l['derrotas']++; }
            unset($l);
        }
    }

    $linhas = array_values($linhas);
    usort($linhas, fn($a, $b) =>
        [$b['pontos'], $b['vitorias'], $b['saldo'], $b['gols_pro'], $a['nome']]
        <=> [$a['pontos'], $a['vitorias'], $a['saldo'], $a['gols_pro'], $b['nome']]);

    foreach ($linhas as $i => $linha) {
        $linhas[$i]['posicao'] = $i + 1;
    }
    return $linhas;
}

/**
 * Um clube do Modo Mundo pronto para o motor de simulacao: escalacao
 * automatica no esquema padrao dele e estilo equilibrado.
 */
function clubeParaSimular(int $idTimeReal): array
{
    $sql = conectar()->prepare('SELECT nome_time, esquema_padrao FROM times_reais WHERE id_time_real = ?');
    $sql->execute([$idTimeReal]);
    $time = $sql->fetch();
    $esquema = isset(ESQUEMAS[$time['esquema_padrao'] ?? '']) ? $time['esquema_padrao'] : '4-3-3';

    return [
        'nome'      => $time['nome_time'],
        'esquema'   => $esquema,
        'estilo'    => 'Equilibrado',
        'titulares' => array_values(montarEscalacaoAutomatica(jogadoresDoTime($idTimeReal), $esquema)),
    ];
}

/**
 * Registra o resultado do jogo do usuario, simula os outros jogos da
 * mesma rodada e avanca o campeonato (ou o encerra, na ultima rodada).
 *
 * Roda DENTRO da transacao de salvarSimulacao(): a partida, as moedas e
 * a rodada do campeonato sao gravadas juntas, ou nada e gravado (RNF03).
 *
 * @param array $jogoCampeonato id_campeonato, id_jogo e rodada (vindos da sessao)
 * @return array ['rodada' => int, 'encerrado' => bool, 'posicao' => ?int, 'premio' => int]
 */
function registrarRodadaDoCampeonato(PDO $banco, int $idUsuario, array $jogoCampeonato,
                                     int $idPartida, int $golsUsuario, int $golsAdversario): array
{
    $idCampeonato = (int) $jogoCampeonato['id_campeonato'];
    $rodada       = (int) $jogoCampeonato['rodada'];

    // trava o campeonato: duas abas jogando a mesma rodada nao passam daqui juntas
    $busca = $banco->prepare('SELECT * FROM campeonatos WHERE id_campeonato = ? AND id_usuario = ? FOR UPDATE');
    $busca->execute([$idCampeonato, $idUsuario]);
    $campeonato = $busca->fetch();

    if (!$campeonato || $campeonato['situacao'] !== 'Em andamento' || (int) $campeonato['rodada_atual'] !== $rodada) {
        throw new RuntimeException('Esta rodada do campeonato ja foi disputada');
    }

    // o jogo do usuario
    $grava = $banco->prepare(
        'UPDATE campeonato_jogos SET gols_mandante = ?, gols_visitante = ?, id_partida = ?
         WHERE id_jogo = ? AND id_campeonato = ? AND rodada = ? AND id_mandante IS NULL AND gols_mandante IS NULL'
    );
    $grava->execute([$golsUsuario, $golsAdversario, $idPartida,
                     (int) $jogoCampeonato['id_jogo'], $idCampeonato, $rodada]);
    if ($grava->rowCount() !== 1) {
        throw new RuntimeException('Jogo do campeonato nao encontrado');
    }

    // os outros jogos da rodada: clube x clube, simulados pelo mesmo motor
    $outros = $banco->prepare(
        'SELECT id_jogo, id_mandante, id_visitante FROM campeonato_jogos
         WHERE id_campeonato = ? AND rodada = ? AND gols_mandante IS NULL'
    );
    $outros->execute([$idCampeonato, $rodada]);
    $placar = $banco->prepare('UPDATE campeonato_jogos SET gols_mandante = ?, gols_visitante = ? WHERE id_jogo = ?');
    foreach ($outros->fetchAll() as $jogo) {
        $resultado = simularPartida(clubeParaSimular((int) $jogo['id_mandante']),
                                    clubeParaSimular((int) $jogo['id_visitante']));
        $placar->execute([$resultado['placar']['mandante'], $resultado['placar']['visitante'], (int) $jogo['id_jogo']]);
    }

    // rodada seguinte, ou fim do campeonato
    if ($rodada < (int) $campeonato['total_rodadas']) {
        $banco->prepare('UPDATE campeonatos SET rodada_atual = rodada_atual + 1 WHERE id_campeonato = ?')
              ->execute([$idCampeonato]);
        return ['rodada' => $rodada, 'encerrado' => false, 'posicao' => null, 'premio' => 0];
    }

    $posicao = 0;
    foreach (classificacao($idCampeonato) as $linha) {
        if ($linha['usuario']) { $posicao = $linha['posicao']; }
    }
    $premio = premioDoCampeonato($posicao);

    $banco->prepare(
        "UPDATE campeonatos SET situacao = 'Finalizado', posicao_final = ?, premio_moedas = ?, data_fim = ?
         WHERE id_campeonato = ?"
    )->execute([$posicao, $premio, date('Y-m-d H:i:s'), $idCampeonato]);

    if ($premio > 0) {
        $banco->prepare('UPDATE usuario SET saldo_moedas = saldo_moedas + ? WHERE id_usuario = ?')
              ->execute([$premio, $idUsuario]);
    }

    return ['rodada' => $rodada, 'encerrado' => true, 'posicao' => $posicao, 'premio' => $premio];
}

/** Campeonato e rodada a que pertence uma partida ja gravada (ou null). */
function campeonatoDaPartida(int $idPartida): ?array
{
    $sql = conectar()->prepare(
        'SELECT j.rodada, c.* FROM campeonato_jogos j
         JOIN campeonatos c ON c.id_campeonato = j.id_campeonato
         WHERE j.id_partida = ?'
    );
    $sql->execute([$idPartida]);
    return $sql->fetch() ?: null;
}

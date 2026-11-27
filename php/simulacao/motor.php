<?php
/* =====================================================================
   MOTOR DE SIMULACAO DA PARTIDA - RF5
   ---------------------------------------------------------------------
   COMO A SIMULACAO FUNCIONA (resumo da matematica usada):

   1) O time e dividido em tres setores, e cada setor tem uma media de
      forca calculada a partir dos 11 titulares:
         - DEFESA .. GOL, LD, LE, ZAG   (o goleiro pesa um pouco mais)
         - MEIO ... VOL, MC, MAT, ME, MD
         - ATAQUE . PD, PE, ATA

   2) O esquema tatico e o estilo de jogo aplicam um ajuste percentual
      nesses valores. Exemplo: "Ofensivo" da +10% no ataque e -9% na
      defesa. Os numeros estao em funcoes.php (ESQUEMAS e ESTILOS).

   3) A quantidade ESPERADA de gols de cada time (chamada de "lambda")
      sai da comparacao entre o ataque de um e a defesa do outro:

            lambda = MEDIA_GOLS * (ataque_do_time / defesa_do_rival) ^ PESO

      - MEDIA_GOLS (1.20) e a media aproximada de gols por time numa
        partida real de futebol;
      - se ataque = defesa, a divisao da 1 e o lambda fica na media;
      - o expoente PESO (3.0) faz a diferenca de forca "pesar" mais:
        um time bem mais forte tende a marcar bem mais.

   4) A POSSE DE BOLA sai da comparacao entre os meio-campos, mais os
      ajustes do esquema e do estilo. Quem fica mais com a bola cria mais
      chances: cada ponto de posse acima de 50% aumenta o lambda em 1%
      (62% de posse = +12% para um time e -12% para o outro).

   5) Com o lambda em maos, sorteamos o numero de gols usando a
      DISTRIBUICAO DE POISSON, que e a distribuicao usada em estatistica
      para contar eventos raros num intervalo de tempo -- exatamente o
      caso dos gols de uma partida. Usamos o algoritmo de Knuth, que so
      precisa de multiplicacoes e de numeros aleatorios simples.

   6) Depois sorteamos QUEM fez cada gol (atacantes tem mais chance),
      em QUE MINUTO, e os cartoes da partida.
   ===================================================================== */

require_once __DIR__ . '/../includes/funcoes.php';
require_once __DIR__ . '/../includes/campeonato.php';   // registrarRodadaDoCampeonato()

/* Constantes da formula (mexa aqui para deixar o jogo mais ou menos
   goleador). */
const MEDIA_GOLS       = 1.20;  // gols esperados quando os times sao iguais
const PESO_DIFERENCA   = 3.0;   // o quanto a diferenca de forca importa
const BONUS_MANDANTE   = 1.06;  // +6% de ataque para quem joga em casa
const MAX_GOLS         = 7;     // trava de seguranca para nao dar 15 x 0
const EFEITO_POSSE     = 0.01;  // +1% de gols esperados por ponto de posse acima de 50%

/**
 * Calcula a media de forca de um setor do time.
 *
 * @param array $titulares  lista de jogadores (com 'posicao' e 'forca_geral')
 * @param array $posicoes   posicoes que fazem parte do setor
 * @return float
 */
function forcaDoSetor(array $titulares, array $posicoes): float
{
    $soma = 0.0;
    $peso = 0.0;

    foreach ($titulares as $jogador) {

        /* O setor e definido pela VAGA que o jogador ocupa no esquema, e
           nao pela posicao de origem dele: um zagueiro escalado como
           atacante joga no ataque, e nao na defesa. */
        $posicaoVaga = $jogador['vaga']['pos'] ?? $jogador['posicao'];

        if (!in_array($posicaoVaga, $posicoes, true)) {
            continue;
        }

        // Fora da posicao natural e das secundarias, ele rende menos (ver forcaNaPosicao)
        $forca = forcaNaPosicao(
            (int) $jogador['forca_geral'],
            $jogador['posicao'],
            $posicaoVaga,
            $jogador['posicoes_secundarias'] ?? []
        );

        // O goleiro pesa 1.5 na defesa porque influencia muito
        $pesoJogador = ($posicaoVaga === 'GOL') ? 1.5 : 1.0;
        $soma += $forca * $pesoJogador;
        $peso += $pesoJogador;
    }

    // Se nao houver ninguem naquele setor, usa a media geral do time
    if ($peso == 0.0) {
        return (float) mediaForca($titulares);
    }

    return $soma / $peso;
}

/**
 * Sorteia um numero de gols seguindo a distribuicao de Poisson.
 * Algoritmo de Knuth: multiplica numeros aleatorios entre 0 e 1 ate o
 * produto ficar menor que e^(-lambda); a quantidade de multiplicacoes
 * feitas e o numero sorteado.
 */
function sortearPoisson(float $lambda): int
{
    $limite = exp(-$lambda);
    $k      = 0;
    $p      = 1.0;

    do {
        $k++;
        $p *= mt_rand() / mt_getrandmax();   // numero aleatorio entre 0 e 1
    } while ($p > $limite && $k < 30);       // o 30 evita laco infinito

    return min($k - 1, MAX_GOLS);
}

/**
 * Sorteia um jogador da lista dando pesos diferentes para cada posicao.
 * Usado para escolher quem fez o gol e quem levou cartao.
 *
 * @param array $titulares  lista de jogadores
 * @param array $pesos      ex: ['ATA' => 10, 'MC' => 4, ...]
 */
function sortearJogadorPorPeso(array $titulares, array $pesos): ?array
{
    $roleta = [];   // "bilhetes" da rifa: quem tem mais peso aparece mais

    foreach ($titulares as $jogador) {
        /* Vale a vaga ocupada: um zagueiro escalado no ataque passa a ter
           chance de atacante de fazer gol (e nao mais a de zagueiro). */
        $posicao = $jogador['vaga']['pos'] ?? $jogador['posicao'];
        $peso    = $pesos[$posicao] ?? 1;
        for ($i = 0; $i < $peso; $i++) {
            $roleta[] = $jogador;
        }
    }

    if (empty($roleta)) {
        return null;
    }

    return $roleta[array_rand($roleta)];
}

/* Chance de cada posicao marcar um gol (atacante marca muito mais) */
const PESO_GOL = ['ATA' => 12, 'PD' => 8, 'PE' => 8, 'MC' => 5, 'MAT' => 7, 'MD' => 5, 'ME' => 5,
                  'VOL' => 2,  'LD' => 2, 'LE' => 2, 'ZAG' => 2, 'GOL' => 0];

/* Chance de cada posicao levar cartao (quem marca mais, falta mais) */
const PESO_CARTAO = ['VOL' => 6, 'ZAG' => 5, 'LD' => 4, 'LE' => 4, 'MC' => 4, 'MAT' => 3, 'MD' => 3, 'ME' => 3,
                     'ATA' => 3, 'PD' => 2, 'PE' => 2, 'GOL' => 1];

/**
 * SIMULA UMA PARTIDA COMPLETA.
 *
 * Cada time deve ser um array assim:
 *   [
 *     'nome'      => 'Corinthians',
 *     'titulares' => [ ['nome'=>..,'posicao'=>..,'forca_geral'=>..], ... ],
 *     'esquema'   => '4-4-2',
 *     'estilo'    => 'Ofensivo',
 *   ]
 *
 * $timeA e o MANDANTE (joga em casa) e $timeB e o VISITANTE.
 *
 * @return array placar, eventos e estatisticas
 */
function simularPartida(array $timeA, array $timeB): array
{
    /* ---------- 1) Forca de cada setor ------------------------------ */
    $setores = [
        'defesa' => ['GOL', 'LD', 'LE', 'ZAG'],
        'meio'   => ['VOL', 'MC', 'MAT', 'ME', 'MD'],
        'ataque' => ['PD', 'PE', 'ATA'],
    ];

    $forcaA = [];
    $forcaB = [];
    foreach ($setores as $nomeSetor => $posicoes) {
        $forcaA[$nomeSetor] = forcaDoSetor($timeA['titulares'], $posicoes);
        $forcaB[$nomeSetor] = forcaDoSetor($timeB['titulares'], $posicoes);
    }

    /* ---------- 2) Ajustes do esquema tatico e do estilo ------------ */
    $ajusteA = ajusteDoTime($timeA);
    $ajusteB = ajusteDoTime($timeB);

    // aplica os percentuais (ex: +10% de ataque vira multiplicar por 1.10)
    $ataqueA = $forcaA['ataque'] * (1 + $ajusteA['ataque'] / 100) * BONUS_MANDANTE;
    $defesaA = $forcaA['defesa'] * (1 + $ajusteA['defesa'] / 100);
    $ataqueB = $forcaB['ataque'] * (1 + $ajusteB['ataque'] / 100);
    $defesaB = $forcaB['defesa'] * (1 + $ajusteB['defesa'] / 100);

    // o meio-campo tambem ajuda um pouco o ataque (30% do peso)
    $ataqueA = $ataqueA * 0.7 + $forcaA['meio'] * 0.3;
    $ataqueB = $ataqueB * 0.7 + $forcaB['meio'] * 0.3;

    /* ---------- 3) Gols esperados (lambda) -------------------------- */
    $lambdaA = MEDIA_GOLS * pow($ataqueA / max($defesaB, 1), PESO_DIFERENCA);
    $lambdaB = MEDIA_GOLS * pow($ataqueB / max($defesaA, 1), PESO_DIFERENCA);

    /* ---------- 4) Posse de bola, que tambem pesa nos gols ---------- */
    $diferencaMeio = $forcaA['meio'] - $forcaB['meio'];
    $posseA = 50
            + ($diferencaMeio * 1.2)                               // meio mais forte, mais bola
            + ($ajusteA['posse'] - $ajusteB['posse'])              // estilo + esquema
            + mt_rand(-3, 3);                                      // um pouco de acaso

    $posseA = (int) round(max(25, min(75, $posseA)));
    $posseB = 100 - $posseA;

    $lambdaA *= 1 + ($posseA - 50) * EFEITO_POSSE;
    $lambdaB *= 1 + ($posseB - 50) * EFEITO_POSSE;

    // trava os valores num intervalo sensato
    $lambdaA = max(0.15, min(4.5, $lambdaA));
    $lambdaB = max(0.15, min(4.5, $lambdaB));

    /* ---------- 5) Sorteia os gols com Poisson ---------------------- */
    $golsA = sortearPoisson($lambdaA);
    $golsB = sortearPoisson($lambdaB);

    /* ---------- 6) Monta os eventos da partida ---------------------- */
    $eventos       = [];
    $minutosUsados = [];

    // -- gols
    foreach ([['A', $golsA, $timeA, 'mandante'], ['B', $golsB, $timeB, 'visitante']] as $lado) {
        [, $quantidade, $time, $ladoNome] = $lado;

        for ($i = 0; $i < $quantidade; $i++) {
            $autor = sortearJogadorPorPeso($time['titulares'], PESO_GOL);
            $eventos[] = [
                'minuto'    => sortearMinuto($minutosUsados),
                'tipo'      => 'gol',
                'jogador'   => $autor ? $autor['nome'] : 'Gol contra',
                'id_jogador'=> $autor ? (int) ($autor['id_jogador'] ?? 0) : 0,
                'lado'      => $ladoNome,
                'nome_time' => $time['nome'],
            ];
        }
    }

    // -- cartoes amarelos (de 0 a 4 na partida inteira)
    $quantidadeAmarelos = mt_rand(0, 4);
    for ($i = 0; $i < $quantidadeAmarelos; $i++) {
        $ehMandante = (mt_rand(0, 1) === 1);
        $time       = $ehMandante ? $timeA : $timeB;
        $punido     = sortearJogadorPorPeso($time['titulares'], PESO_CARTAO);
        if (!$punido) { continue; }

        $eventos[] = [
            'minuto'    => sortearMinuto($minutosUsados),
            'tipo'      => 'amarelo',
            'jogador'   => $punido['nome'],
            'id_jogador'=> (int) ($punido['id_jogador'] ?? 0),
            'lado'      => $ehMandante ? 'mandante' : 'visitante',
            'nome_time' => $time['nome'],
        ];
    }

    // -- cartao vermelho: acontece em cerca de 8% das partidas
    if (mt_rand(1, 100) <= 8) {
        $ehMandante = (mt_rand(0, 1) === 1);
        $time       = $ehMandante ? $timeA : $timeB;
        $expulso    = sortearJogadorPorPeso($time['titulares'], PESO_CARTAO);
        if ($expulso) {
            $eventos[] = [
                'minuto'    => sortearMinuto($minutosUsados),
                'tipo'      => 'vermelho',
                'jogador'   => $expulso['nome'],
                'id_jogador'=> (int) ($expulso['id_jogador'] ?? 0),   // usado na suspensao do Meu Time
                'lado'      => $ehMandante ? 'mandante' : 'visitante',
                'nome_time' => $time['nome'],
            ];
        }
    }

    // coloca os eventos em ordem de minuto
    usort($eventos, fn($x, $y) => $x['minuto'] <=> $y['minuto']);
    $eventos = aplicarExpulsoes($eventos, $timeA['titulares'], $timeB['titulares']);

    /* ---------- 7) Demais estatisticas ------------------------------ */
    // finalizacoes: proporcionais aos gols esperados
    $finalizacoesA = max($golsA, (int) round($lambdaA * 4.5) + mt_rand(0, 4));
    $finalizacoesB = max($golsB, (int) round($lambdaB * 4.5) + mt_rand(0, 4));

    $estatisticas = [
        'posse_mandante'         => $posseA,
        'posse_visitante'        => $posseB,
        'finalizacoes_mandante'  => $finalizacoesA,
        'finalizacoes_visitante' => $finalizacoesB,
        'chutes_gol_mandante'    => max($golsA, (int) round($finalizacoesA * 0.42)),
        'chutes_gol_visitante'   => max($golsB, (int) round($finalizacoesB * 0.42)),
        'escanteios_mandante'    => (int) round($posseA / 9) + mt_rand(0, 3),
        'escanteios_visitante'   => (int) round($posseB / 9) + mt_rand(0, 3),
        'faltas_mandante'        => mt_rand(6, 18),
        'faltas_visitante'       => mt_rand(6, 18),

        /* A TATICA USADA fica guardada aqui dentro porque o RF4 (historico)
           precisa exibi-la, e a tabela simulacoes_partidas do dicionario de
           dados nao tem colunas proprias para isso. Como "estatisticas" e
           um campo TEXT em JSON, cabe tudo sem mudar o banco. */
        'esquema_mandante'  => $timeA['esquema'] ?? '-',
        'estilo_mandante'   => $timeA['estilo']  ?? '-',
        'esquema_visitante' => $timeB['esquema'] ?? '-',
        'estilo_visitante'  => $timeB['estilo']  ?? '-',

        // guardamos tambem os dados tecnicos, uteis para o TCC
        'gols_esperados_mandante'  => round($lambdaA, 2),
        'gols_esperados_visitante' => round($lambdaB, 2),
    ];

    return [
        'placar' => [
            'mandante'  => $golsA,
            'visitante' => $golsB,
        ],
        'eventos'      => $eventos,
        'estatisticas' => $estatisticas,
    ];
}

/**
 * Percorre os eventos (ja em ordem de minuto) aplicando as regras de expulsao:
 *  - o 2o amarelo do mesmo jogador vira cartao VERMELHO (ele e expulso, e
 *    isso conta para a suspensao do Meu Time, como o vermelho direto);
 *  - quem ja foi expulso nao leva mais cartao;
 *  - se o sorteio deu a ele um gol depois da expulsao, o gol passa para um
 *    companheiro que ainda esta em campo.
 * Os cartoes e os gols sao sorteados separados, por isso a regra vem depois.
 */
function aplicarExpulsoes(array $eventos, array $titularesA, array $titularesB): array
{
    $chave      = fn($e) => $e['lado'] . '|' . (!empty($e['id_jogador']) ? 'id' . $e['id_jogador'] : $e['jogador']);
    $amarelos   = [];   // chave do jogador => quantos amarelos ja levou
    $expulsos   = [];   // chave do jogador => true
    $titulares  = ['mandante' => $titularesA, 'visitante' => $titularesB];
    $resultado  = [];

    foreach ($eventos as $e) {
        $k = $chave($e);

        if ($e['tipo'] === 'amarelo' || $e['tipo'] === 'vermelho') {
            if (isset($expulsos[$k])) {
                continue;                                     // ja saiu de campo
            }
            if ($e['tipo'] === 'amarelo') {
                $amarelos[$k] = ($amarelos[$k] ?? 0) + 1;
                $resultado[] = $e;
                if ($amarelos[$k] < 2) {
                    continue;
                }
                // 2o amarelo: o vermelho vem logo em seguida, no mesmo minuto
                $e['tipo']   = 'vermelho';
                $e['motivo'] = 'segundo amarelo';
            }
            $expulsos[$k] = true;
            $resultado[] = $e;
            continue;
        }

        if ($e['tipo'] === 'gol' && isset($expulsos[$k])) {
            // o gol fica com um companheiro que ainda esta em campo
            $emCampo = array_values(array_filter($titulares[$e['lado']], function ($j) use ($e, $expulsos, $chave) {
                return !isset($expulsos[$chave(['lado' => $e['lado'], 'id_jogador' => $j['id_jogador'] ?? 0, 'jogador' => $j['nome']])]);
            }));
            $novo = sortearJogadorPorPeso($emCampo, PESO_GOL);
            $e['jogador']    = $novo ? $novo['nome'] : 'Gol contra';
            $e['id_jogador'] = $novo ? (int) ($novo['id_jogador'] ?? 0) : 0;
        }
        $resultado[] = $e;
    }
    return $resultado;
}

/**
 * Soma os ajustes do esquema tatico com os do estilo de jogo.
 * Devolve percentuais de ataque, defesa e posse.
 */
function ajusteDoTime(array $time): array
{
    $esquema = ESQUEMAS[$time['esquema']]['ajuste'] ?? ['ataque' => 0, 'defesa' => 0, 'posse' => 0];
    $estilo  = ESTILOS[$time['estilo']]             ?? ['ataque' => 0, 'defesa' => 0, 'posse' => 0];

    return [
        'ataque' => $esquema['ataque'] + $estilo['ataque'],
        'defesa' => $esquema['defesa'] + $estilo['defesa'],
        'posse'  => $esquema['posse']  + $estilo['posse'],
    ];
}

/**
 * Sorteia um minuto entre 1 e 90 que ainda nao foi usado,
 * para dois eventos nao cairem no mesmo minuto.
 */
function sortearMinuto(array &$usados): int
{
    for ($tentativa = 0; $tentativa < 40; $tentativa++) {
        $minuto = mt_rand(1, 90);
        if (!in_array($minuto, $usados, true)) {
            $usados[] = $minuto;
            return $minuto;
        }
    }
    return mt_rand(1, 90);   // desiste e repete um minuto (nao tem problema)
}

/**
 * SALVA O RESULTADO NO BANCO e, quando for o caso, credita as moedas.
 *
 * Regra do TCC:
 *   - Modo "Meu Time" + tipo "Competitiva" (RF14) -> credita moedas
 *   - Modo "Meu Time" + tipo "Campeonato" (RF15)  -> credita moedas e registra
 *     a rodada do campeonato (ver campeonato.php)
 *   - Modo "Mundo" (amistoso, RF12)               -> NAO credita nada
 *
 * @param array|null $jogoCampeonato jogo do campeonato que esta partida decide
 * @return array ['id_partida' => int, 'moedas_ganhas' => int, 'campeonato' => ?array]
 */
function salvarSimulacao(
    int $idUsuario,
    string $modoJogo,
    string $tipoPartida,
    string $nomeMandante,
    string $escudoMandante,
    string $nomeVisitante,
    string $escudoVisitante,
    array $resultado,
    ?array $jogoCampeonato = null
): array {
    $banco = conectar();

    $golsMandante  = (int) $resultado['placar']['mandante'];
    $golsVisitante = (int) $resultado['placar']['visitante'];

    /* ---- Quantas moedas o usuario ganha? --------------------------- */
    $moedas = 0;
    $ganhaMoedas = ($modoJogo === 'Meu Time' && in_array($tipoPartida, ['Competitiva', 'Campeonato'], true));

    if ($ganhaMoedas) {
        // No modo Meu Time, o usuario e sempre o mandante
        if     ($golsMandante >  $golsVisitante) $moedas = MOEDAS_VITORIA;
        elseif ($golsMandante === $golsVisitante) $moedas = MOEDAS_EMPATE;
        else                                      $moedas = MOEDAS_DERROTA;
    }

    /* ---- Grava tudo dentro de uma TRANSACAO (RNF01) ----------------
       Assim, ou grava a partida E credita as moedas, ou nao faz nada.
       Isso evita o usuario ganhar moedas sem a partida ser registrada
       (ou o contrario) se der algum erro no meio do caminho. */
    try {
        $banco->beginTransaction();

        $insere = $banco->prepare(
            'INSERT INTO simulacoes_partidas
                (id_usuario, modo_jogo, tipo_partida, time_mandante, escudo_mandante,
                 time_visitante, escudo_visitante,
                 placar_mandante, placar_visitante, eventos_partida, estatisticas,
                 moedas_ganhas, data_hora)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'
        );
        $insere->execute([
            $idUsuario, $modoJogo, $tipoPartida, $nomeMandante, $escudoMandante,
            $nomeVisitante, $escudoVisitante,
            $golsMandante, $golsVisitante,
            json_encode($resultado['eventos'],      JSON_UNESCAPED_UNICODE),
            json_encode($resultado['estatisticas'], JSON_UNESCAPED_UNICODE),
            $moedas, date('Y-m-d H:i:s'),
        ]);

        $idPartida = (int) $banco->lastInsertId();

        if ($moedas > 0) {
            $creditar = $banco->prepare(
                'UPDATE usuario SET saldo_moedas = saldo_moedas + ? WHERE id_usuario = ?'
            );
            $creditar->execute([$moedas, $idUsuario]);
        }

        /* Partida de campeonato: grava o placar na rodada, simula os
           outros jogos dela e avanca (ou encerra) o campeonato, tudo
           nesta mesma transacao. */
        $campeonato = null;
        if ($jogoCampeonato !== null) {
            $campeonato = registrarRodadaDoCampeonato(
                $banco, $idUsuario, $jogoCampeonato, $idPartida, $golsMandante, $golsVisitante
            );
        }

        $banco->commit();
    } catch (Throwable $e) {
        if ($banco->inTransaction()) {
            $banco->rollBack();
        }
        error_log('Erro ao salvar simulacao: ' . $e->getMessage());
        throw $e;   // quem chamou mostra a Msg5 de erro
    }

    return ['id_partida' => $idPartida, 'moedas_ganhas' => $moedas, 'campeonato' => $campeonato];
}

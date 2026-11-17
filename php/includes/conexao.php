<?php
/* =====================================================================
   CONEXAO COM O BANCO DE DADOS (PDO)
   ---------------------------------------------------------------------
   Usamos PDO com "prepared statements" em todo o sistema.
   Isso protege contra SQL Injection (RNF01 - Seguranca), porque os
   valores digitados pelo usuario nunca sao colados dentro do SQL.
   ===================================================================== */

require_once __DIR__ . '/config.php';

/**
 * Devolve a conexao com o banco.
 * Guarda a conexao numa variavel estatica para nao abrir varias conexoes
 * na mesma requisicao.
 */
function conectar(): PDO
{
    static $pdo = null;

    if ($pdo !== null) {
        return $pdo;
    }

    // DSN = endereco do banco no formato que o PDO entende
    $dsn = 'mysql:host=' . DB_HOST . ';port=' . DB_PORT . ';dbname=' . DB_NOME . ';charset=utf8mb4';

    try {
        $pdo = new PDO($dsn, DB_USUARIO, DB_SENHA, [
            // erros do banco viram excecoes (mais facil de descobrir problemas)
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            // resultados vem como array associativo ($linha['nome'])
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            // usa prepared statements de verdade no servidor MySQL
            PDO::ATTR_EMULATE_PREPARES   => false,
        ]);
    } catch (PDOException $e) {
        // Mensagem amigavel (RNF02 - Usabilidade). O detalhe tecnico vai
        // para o log do servidor, nao para a tela do usuario.
        error_log('Erro de conexao: ' . $e->getMessage());
        http_response_code(500);
        header('Content-Type: text/html; charset=UTF-8');
        exit('<h2 style="font-family:sans-serif;color:#fff;background:#111;padding:30px">'
           . 'Não foi possível conectar ao banco de dados.<br><br>'
           . 'Verifique se o MySQL do XAMPP está ligado e se o arquivo '
           . '<code>php/includes/config.php</code> está com usuário e senha corretos.'
           . '</h2>');
    }

    return $pdo;
}

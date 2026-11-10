/* =====================================================================
   FUNCOES GERAIS DO SITE
   Carregado em todas as telas, no <head> (ver php/includes/cabecalho.php),
   antes dos arquivos de cada tela -- por isso as funcoes daqui podem ser
   usadas por eles.
   ===================================================================== */

/* ---------------------------------------------------------------------
   AJUDANTES USADOS POR MAIS DE UMA TELA
   (js/gerenciar_time.js e js/escolha_time.js)
   --------------------------------------------------------------------- */

/* Evita que um nome com "<", "&" ou aspas quebre o HTML montado em JavaScript */
function esc(texto) {
    const div = document.createElement('div');
    div.textContent = String(texto);
    return div.innerHTML.replace(/"/g, '&quot;').replace(/'/g, '&#39;');
}

/* "#RRGGBB" -> [r, g, b] (ou null se a cor nao estiver nesse formato) */
function rgbDe(hex) {
    const limpo = String(hex || '').replace('#', '');
    if (!/^[0-9a-f]{6}$/i.test(limpo)) { return null; }
    return [0, 2, 4].map(function (i) { return parseInt(limpo.substr(i, 2), 16); });
}

/* Luminancia relativa (0 = preto, 1 = branco) de uma cor [r, g, b] de 0 a 255.
   E a mesma conta usada no calculo de contraste de acessibilidade. */
function luminanciaDe(rgb) {
    const canais = rgb.map(function (valor) {
        const c = valor / 255;
        return c <= 0.03928 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
    });
    return 0.2126 * canais[0] + 0.7152 * canais[1] + 0.0722 * canais[2];
}

/* Cor do numero dentro da camisa: escura quando a cor do time e clara
   (ex.: branco, amarelo) e branca quando e escura (ex.: azul, vinho).
   Mesma regra de corDoNumeroNaCamisa(), em php/includes/campo.php. */
function corDoNumero(corFundo) {
    const rgb = rgbDe(corFundo);
    if (!rgb) { return '#17120a'; }
    return luminanciaDe(rgb) > 0.18 ? '#17120a' : '#ffffff';
}

/* ---------------------------------------------------------------------
   DUPLO CLIQUE
   Clicar duas vezes bem rapido num botao enviaria o formulario duas vezes
   (ex.: comprar dois pacotes e ver so um ser aberto). Depois do primeiro
   envio, o mesmo formulario nao e enviado de novo ate a pagina trocar.
   --------------------------------------------------------------------- */
document.addEventListener('submit', function (evento) {
    const formulario = evento.target;
    if (formulario.dataset.enviado === '1') {
        evento.preventDefault();
        return;
    }
    formulario.dataset.enviado = '1';
});

/* ---------------------------------------------------------------------
   AVISOS QUE SOMEM SOZINHOS
   Tempo que os avisos (Msg1 a Msg15) ficam na tela, em milissegundos.
   O aviso de ERRO fica mais tempo de proposito: quando algo da errado o
   usuario precisa de mais tempo para ler e entender o que aconteceu.
   Se quiser mudar a duracao, e so alterar estes dois numeros.
   (Informacao que precisa FICAR na tela usa a classe .aviso-fixo, que
   este codigo nao esconde.)
   --------------------------------------------------------------------- */
const TEMPO_AVISO_OK   = 2500;   // 2,5 segundos
const TEMPO_AVISO_ERRO = 5000;   // 5 segundos

document.addEventListener('DOMContentLoaded', function () {

    document.querySelectorAll('.aviso').forEach(function (aviso) {

        const ehErro = aviso.classList.contains('aviso-erro');
        const tempo  = ehErro ? TEMPO_AVISO_ERRO : TEMPO_AVISO_OK;

        /* Faz o aviso desaparecer encolhendo, em vez de sumir de uma vez.
           Precisamos fixar a altura atual em pixels antes de mandar ela
           para zero, porque o navegador nao consegue animar a partir de
           uma altura "automatica". */
        function sumir() {
            aviso.style.maxHeight = aviso.scrollHeight + 'px';

            requestAnimationFrame(function () {
                aviso.style.maxHeight     = '0';
                aviso.style.opacity       = '0';
                aviso.style.marginBottom  = '0';
                aviso.style.paddingTop    = '0';
                aviso.style.paddingBottom = '0';
            });

            // tira da pagina depois que a animacao termina
            setTimeout(function () { aviso.remove(); }, 400);
        }

        const relogio = setTimeout(sumir, tempo);

        // Clicar no aviso fecha ele na hora, sem esperar o tempo acabar
        aviso.style.cursor = 'pointer';
        aviso.title = 'Clique para fechar';
        aviso.addEventListener('click', function () {
            clearTimeout(relogio);   // cancela o relogio para nao sumir duas vezes
            sumir();
        });
    });

});

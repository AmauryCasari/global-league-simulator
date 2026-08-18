/* =====================================================================
   FUNCOES GERAIS DO SITE
   Carregado em todas as telas (esta no rodape.php).
   ===================================================================== */

/* Tempo que os avisos (Msg1 a Msg14) ficam na tela, em milissegundos.
   O aviso de ERRO fica mais tempo de proposito: quando algo da errado o
   usuario precisa de mais tempo para ler e entender o que aconteceu.
   Se quiser mudar a duracao, e so alterar estes dois numeros. */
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

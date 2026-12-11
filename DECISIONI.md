# DECISIONI

Scelte non specificate nel documento di progetto. Criterio: la soluzione più semplice e
leggibile per il giocatore.

## Tecnica
- **Renderer "Compatibilità" (OpenGL)** invece di Forward+: il gioco è 2D pixel art, così gira
  su più macchine (anche integrate) senza differenze visive.
- **Risoluzione di riferimento 1280x720**, stretch `canvas_items`/`expand`. Filtro "nearest" globale.
- **Grafica segnaposto generata via codice** (`scripts/view/art.gd`). Ogni sprite ha un nome;
  se esiste `assets/sprites/<nome>.png` viene usato al posto del segnaposto (elenco in
  `assets/sprites/README.md`).
- **Carattere dei titoli**: Press Start 2P (licenza OFL, in `assets/fonts/`). Numeri e testi
  usano il carattere predefinito di Godot, pulito e leggibile.
- **Tavolozza**: 17 colori in `ui/palette.gd`; i file di dati indicano il colore per nome.
- Test automatici: `tests/smoke_test.gd` (headless) e `tests/screenshot.gd`. Non fanno parte del gioco.

## Mappa
- Mappa a croce di 5 settori 16x12 (centrale + N, S, E, O). Le zone d'angolo sono vuote.
- **Base 2x2** al centro del settore centrale.
- Percorsi fissi definiti come punti di svolta nei file dei settori. Il settore Ovest
  **prolunga** il percorso centrale (l'ingresso si sposta più lontano), gli altri aggiungono
  un nuovo ingresso.
- I percorsi dei settori non ancora aperti sono disegnati come **sentiero tratteggiato**: non
  ci si può costruire sopra, così il giocatore vede già dove passeranno i nemici in futuro.
- Gli **ingressi attivi** sono segnati da una freccia rossa lampeggiante.
- I giacimenti di minerale si possono usare solo per le Miniere.

## Combattimento
- Colpi istantanei (nessun proiettile fisico): più leggibile e più semplice da bilanciare.
  Il Cannone applica il danno ad area sul bersaglio.
- Le torri mirano al nemico più avanti lungo il percorso.
- Camera: WASD/frecce o tasto centrale per spostarsi, rotellina per lo zoom a scatti interi
  (x2..x5, default x3) per mantenere i pixel nitidi.

## Interfaccia (Tappa 2)
- Il nemico "Base" del documento si chiama **Fante** in gioco, per non confonderlo con la Base.
- Modalità predefinita: **Ispeziona**. Clic destro o Esc tornano sempre a Ispeziona.
- Tasti: B/C/I/X modalità, 1-9 struttura nel menu Costruisci, Invio avvia l'ondata,
  Spazio pausa, F1/F2/F3 velocità x1/x2/x3, E/R/H livelli di visualizzazione, Tab Panoramica.
  WASD/frecce spostano la camera (quindi le velocità non sono su 1/2/3, usati dal menu).
- In pausa si può comunque costruire, ispezionare e demolire.
- Il cursore del sistema cambia forma (freccia / croce / mano / divieto) e in più la casella
  sotto il mouse è evidenziata col colore della modalità.
- Il riquadro accanto al cursore mostra costo, manutenzione e il motivo se la casella non è valida.
- Il pulsante Rete [C] resta visibile ma disattivato finché l'energia non è sbloccata:
  il suggerimento dice quando arriva.
- Demolire restituisce il 50% del valore residuo (costo × stato) e il rimborso è registrato
  alla voce "rimborsi".

## Energia (Tappa 3)
- **La Base produce un po' di energia** (6) con raggio 5: le prime torri vicino alla Base
  funzionano subito quando compare l'energia, senza che il gioco "si rompa".
- Due nodi (Base, Generatore, Traliccio) sono collegati se la distanza è entro il **raggio
  maggiore** dei due. Una torre è collegata se è entro il raggio di un nodo.
- Ogni torre si collega al nodo raggiungibile con **meno tralicci** dal generatore più vicino.
  Perdita: ogni traliccio attraversato richiede il 2% in più (fattore 0,98^n).
- Rapporto di rete = produzione / richiesta (max 100%): tutte le torri della rete sparano con
  quella frazione della cadenza.
- L'icona fulmine compare quando l'energia ricevuta è insufficiente (assente o parziale).
- Nel livello Rete (tasto E, automatico in modalità Rete) i collegamenti sono azzurri e le
  strutture colorate per energia: verde piena, giallo parziale, rosso assente/scollegata.
- Il calcolo della rete gira 4 volte al secondo e subito dopo ogni costruzione/demolizione.

## Munizioni (Tappa 4)
- **Un solo tipo di scorta nei depositi** ("munizioni"): ogni torre consuma una quantità per
  colpo scritta nei dati (Mitragliera 0,25, Antiaereo 0,4, Cannone pesante 1). Più semplice da leggere di due magazzini separati; la
  differenza leggere/pesanti resta nel danno contro i Corazzati.
- La Fabbrica trasforma **soldi** in munizioni (costo per unità nei dati); il minerale produce
  reddito tramite le Miniere.
- La **Base ha un piccolo deposito con produzione propria** (60 unità, 1,5/s, raggio 4): le
  torri vicino alla Base non restano a secco appena compaiono le munizioni.
- Rifornimento e produzione avvengono **solo durante l'ondata**, una volta al secondo
  (la preparazione non ha tempo). Una torre nuova arriva con la scorta piena; un deposito nuovo
  arriva vuoto.
- Ogni secondo vengono rifornite **prima le torri più scariche**, dal deposito nel cui raggio
  si trovano (il più vicino). Trasporto = unità × caselle di distanza × costo per casella.
- Il costo delle munizioni è pagato dalla fabbrica (voce "munizioni") ma **attribuito anche
  alla torre che le riceve**, così il costo per uccisione di ogni torre è realistico.
- Le fabbriche producono solo se c'è spazio nei depositi vicini (nessuno spreco), riempiendo
  prima il deposito più vuoto.

## Economia e usura (Tappa 5)
- Il **periodo contabile** di un'ondata comprende la sua preparazione (costruzioni), l'ondata
  e i conti di fine ondata (miniere e manutenzione).
- Il **saldo dell'ondata** è operativo: taglie + miniere − manutenzione − munizioni − trasporto
  − riparazioni. Costruzioni e rimborsi sono investimenti e sono mostrati a parte.
- **Saldo previsto** = taglie della prossima ondata (note in anticipo) + miniere − manutenzione
  − munizioni e trasporto dell'ultima ondata.
- "In rosso" = soldi sotto zero a fine ondata. Dopo 2 ondate consecutive in rosso, se i soldi
  sono ancora negativi all'avvio, il 30% delle strutture (Base esclusa) si ferma **per
  quell'ondata**; in preparazione ripartono. L'avviso è scritto in alto durante la preparazione.
- Non si può costruire né riparare senza soldi sufficienti (i soldi vanno in negativo solo per
  costi automatici).
- **Usura da contatto**: i nemici a terra usurano le strutture entro 1 casella dal loro passo
  (valore per nemico nei dati). Costruire attaccati al percorso costa di più in riparazioni.
- Efficienza sotto il 50%: cala in proporzione (al 25% di stato rende il 50%). Vale per
  cadenza delle torri, produzione dei generatori, delle fabbriche e reddito delle miniere.
- La Miniera si sblocca insieme a munizioni e settori (si costruisce solo sui giacimenti).
- Barra di stato sopra le strutture usurate (verde sopra il 50%, rossa sotto).

## Statistiche, Panoramica e rapporto (Tappa 6)
- Il registro conserva per ogni struttura i totali e lo **storico per ondata** (danno,
  uccisioni, costo, tempi di inattività per motivo, munizioni ed energia consumate,
  manutenzione). Le strutture demolite restano nel registro ma non nella tabella.
- **Costo per uccisione** = costo totale attribuito (costruzione, manutenzione, riparazioni,
  trasporto, munizioni ricevute) / uccisioni. Senza uccisioni vale "—" e conta come il peggiore.
- Inattività: "niente bersagli" è considerato un problema di **posizionamento**, non uno
  spreco di risorse: compare nei Problemi ma non negli sprechi del rapporto.
- Colori della tabella Strutture: calcolati solo sulle torri, almeno 1 verde e 1 rossa
  quando ci sono almeno 2 torri.
- La Panoramica mostra sia "Ultima ondata" sia "In corso" (il periodo attuale) nel bilancio.
- Il rapporto di fine ondata usa i dati **dell'ondata appena finita**; la tabella usa i totali.
- I Problemi sono ordinati per gravità (rosso, giallo, grigio); ogni avviso porta alla struttura.
- Tab apre/chiude la Panoramica anche durante l'ondata; Esc la chiude. Mentre è aperta il
  gioco è in pausa; alla chiusura torna lo stato di pausa precedente.

## Settori, nemici e sblocco progressivo (Tappa 7)
- La scelta del settore compare all'inizio della preparazione delle ondate 5, 10, 15, 20
  (finché ci sono settori bloccati); **finché non si sceglie, l'ondata non può partire**.
- Rischio del settore = moltiplicatore di vita dei nemici che entrano da lì (basso +0%,
  medio +20%, alto +40%), scritto sulla scheda insieme a giacimenti e nuovo ingresso.
  Passando col mouse su una scheda la camera mostra il settore evidenziato e il futuro ingresso.
- Con più ingressi i nemici di un'ondata sono distribuiti a turno tra gli ingressi attivi.
- I Volanti partono dagli ingressi attivi e volano in linea retta verso la Base; ombra a terra
  per distinguerli. Laser e Cannone non li colpiscono: solo l'Antiaereo.
- Comparsa dei tipi (curva delle ondate): Veloci dall'ondata 3, Corazzati dalla 5, Volanti dalla 8.
- Sblocchi in `data/unlocks/` (ondata, flag, titolo, testo). Le strutture con quel flag
  diventano costruibili e l'ingegnera le elenca. Prima dello sblocco i sistemi relativi sono
  **invisibili** (niente icone, righe o costi).
- L'ingegnera si chiama **Kira**; i suoi messaggi si mettono in coda e si chiudono con un clic.
- Le informazioni sulla prossima ondata (numero, evento) sono in alto; il dettaglio per tipo
  è nel suggerimento e nell'avviso grande di inizio ondata.
- I pulsanti dei livelli di visualizzazione sono in alto a sinistra (la barra in basso resta
  per modalità e fasi) e compaiono solo quando il livello serve.

## Mappa di calore, salvataggio, rifinitura (Tappa 8)
- Mappa di calore con tre viste, una alla volta, tasto H a rotazione: **Passaggi** (tempo
  trascorso dai nemici in ogni casella), **Uccisioni** (dove muoiono), **Sfondamenti** (caselle
  attraversate dai nemici che poi hanno raggiunto la Base). I dati sono cumulativi su tutta la
  partita e vengono salvati.
- Salvataggio in `user://savegame.json`, automatico all'inizio di ogni preparazione; all'avvio
  la partita viene ricaricata da sola. "Nuova partita" (nella Panoramica, con conferma, o a
  Base distrutta) cancella il salvataggio. Se si chiude il gioco a Base distrutta, al riavvio
  si riparte dall'ultima preparazione salvata.
- **Un settore appena aperto attiva il suo ingresso dall'ondata successiva**: c'è sempre una
  preparazione per difendere il nuovo ingresso, segnato da un riquadro giallo lampeggiante.
- Le **taglie crescono con la vita dei nemici** (parametro `bounty_hp_scaling` della curva):
  altrimenti le ondate avanzate diventano impossibili da finanziare.
- L'avviso grande "Preparazione" compare solo all'ondata 1: dopo, al suo posto c'è il rapporto.
- Il dialogo dell'ingegnera sta in basso al centro per non coprire il menu Costruisci.

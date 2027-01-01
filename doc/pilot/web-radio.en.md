# Radio on the VEAF website

The VEAF website can listen and talk on SRS, from the browser, with neither DCS nor an SRS client.
Use it to follow what is said on a server, to hold a frequency from the ground (controller, game master), or to send a message read by a synthetic voice.
Pilots in flight hear you on their SRS radio, like any other player.

The screenshots show a demonstration mission: the pilots and the frequencies are made up.

The radio pages of the website are in French only: this page gives each label in French, with its meaning.

## What you need {#requirements}

- **An account on the website, signed in.** Without one, the page invites you to sign up on the website for the public servers, and to join the VEAF for the private ones.
- **The right to use this server's radio.** The DCS server decides, as in game:
  - on a **private** server (it has a password), VEAF cadets and members listen and talk;
  - on a **public** server, any signed-in account listens and talks.

  A site administrator can open every server to a guest, by hand or from their roles on the VEAF Discord: the "listen" role alone, or "listen and talk".
  The page lists only the servers you may listen to; when a private server is left out, it invites you to join the VEAF.
  On a server where you may not talk, the message form does not offer it, and the live radio has no talk button.
  An administrator can also ban you from the radio: you keep listening, you lose talking.
- **A recent browser.** The page checks by itself that the browser can play live radio; otherwise it says so and recommends a recent Chrome, Edge or Firefox.
- **A microphone, to talk only.** Listening needs none.
  The browser asks for the microphone at the first transmission, not at connection.
  That first press does not transmit: allow the microphone, then press again to talk.
  When it is refused, the page shows « Le micro n'est pas accessible : autorisez-le dans le navigateur. » (the microphone is not available: allow it in the browser): allow the microphone for veaf.org in the browser's settings, then try again.
- **A running DCS server, with an SRS server the site knows.**

## Where to find it {#where}

The radio has two entrances, which share the same connection:

- **the Message radio page** (<https://www.veaf.org/radio>), from the site menu, or from the antenna icon next to a server on the servers page;
- **the headset of the website map**, a campaign's or a server's, among the tools of the top bar (see [Radio from the map](#map-radio)).

![The Message radio page: the message form at the top, the live radio at the bottom](../assets/img/pilot/web-radio-page.jpg)

The menu entry and the antenna icon only show if you may talk.
With the "listen" role alone, or banned from the radio, go straight to <https://www.veaf.org/radio>, or use the map's headset.

The connection stays open when you go from the radio page to the map, and back.
It closes as soon as you go to another page of the site.

## Connecting and listening {#listen}

1. On the Message radio page, pick the DCS server in the **Serveur DCS** list.
2. In the **Radio en direct** (live radio) box, click **Se connecter** (connect).
3. Pick the **Coalition** you show under in SRS: Bleu (blue), Rouge (red) or Neutre (neutral).
4. Tune the radio: type the frequency in MHz and pick AM or FM, or take a channel from the **Canal** list.
   **Ajouter une radio** (add a radio) adds another one, up to ten.
5. Click **Appliquer** (apply).

You then hear the tuned frequencies.
The name of whoever talks shows under the radio, which is framed in its colour during the transmission (red on the guard).

![The live radio connected to Public 1, with two radios tuned: Pilote 1 talks on radio 1, framed in green](../assets/img/pilot/web-radio-connected.png)

In SRS, pilots see you under the callsign **WEB** followed by your site nickname.

**The Canal list** offers:

- the channels the mission publishes for the chosen coalition, sorted by heading (flights, support, airfields…);
- each airfield's VHF frequency, as DCS gives it.

![The Canal list open: airfields, support, JTAC, flights, then the airfields' VHF frequencies](../assets/img/pilot/web-radio-channels.png)

A mission that publishes no channel leaves only the airfields and typing by hand.
The channel's name shows above the radio; « Manuel » means the frequency is not a channel's.

**Every change needs Appliquer.**
As long as it is not applied, you can neither talk nor send a message on the changed radio.

### One colour per radio {#colours}

Each radio has its colour, in the round swatch beside « Radio 1 », « Radio 2 »…
At first, radio 1 is green, radio 2 orange, radio 3 purple, and so on.
To change it, click the swatch, then one of the ten colours: it changes at once, without **Appliquer**.

The colour tells which radio hears whom:

- the receiving radio is framed in its colour, and the name of whoever talks is written in that colour;
- on the map, the pilot who talks gets a halo of the same colour (see [Radio from the map](#map-radio)).

The palette has neither red nor blue: they are the sides' colours, and red is the guard's.
A pilot heard on the guard stays red, whatever the radio.

The browser remembers each radio's colour.
Removing a radio moves the next ones up with their colour and their key.

## Listening settings {#audio}

| Setting | Effect |
|---|---|
| Effets radio | the filters, the hiss and the start and end clicks of a transmission, as in the SRS client |
| Gain automatique | brings each voice to an even level, as the SRS client |
| Annulation d'écho (haut-parleurs) | removes the loudspeakers' sound from the microphone; useless with a headset, off by default |
| Volume, G / D | each radio's volume and its place between the left (G) and the right (D) ear |

The browser remembers the three boxes (effects, gain, echo); the volume and the left-right place are not kept from one visit to the next.

## Talking {#talk}

There are three ways to talk on a radio:

- hold the radio's **Parler** (talk) button;
- hold the **push-to-talk key**, which transmits on the selected radio;
- hold a **radio's own key**, if you gave it one, which transmits on that radio.

![One radio: its round selection button, its colour swatch, the « touche » (key) button, the Parler (talk) and Synthèse (synthetic voice) buttons, the volume and the left-right place](../assets/img/pilot/web-radio-talk.png)

The selected radio is the one whose round button is ticked before « Radio 1 », « Radio 2 »…
Keys **1** to **9** and **0** select radios 1 to 10, as in SRS.

**The push-to-talk key** is the space bar, at first.
To take another one, click **Changer** (change) next to « Touche pour parler », then press the key you want.
Escape cancels.
Digits, Escape, Tab and the Windows key cannot be used.
The browser remembers your key.

**A key per radio.** Each radio can also have its own key, besides the push-to-talk key.
Click the **touche** (key) button next to « Radio 2 », then press the key you want.
While you hold it, it transmits on radio 2, even when another radio is selected, and the selected radio does not change.
The cross next to the key removes it.
A key has one role only: the push-to-talk key, or the key of one radio.
A key already taken is refused, with its role.
If you hold two keys at once, the first one transmits; the second does nothing.
The browser remembers each radio's key.

The keys work even when the map's radio panel is closed.
They do nothing while you type in a text field.

!!! warning "The key only works in the website's window"
    The browser only gets the keys when its window is in front.
    When you are in DCS, the site's push-to-talk key does nothing.
    In flight, keep your usual SRS client: the site's radio is for those who are not in the cockpit.

Leaving the browser window during a transmission ends it.

**Simultané (simultaneous).**
Tick **Simultané** on a radio for it to transmit too when another one talks, as SRS's simultaneous transmission.
One transmission goes out on 4 frequencies at most: the selected radio and 3 radios in simultaneous.

**Veille garde (guard watch).**
Tick **Veille garde** to also hear the band's guard: 243.0 on a UHF radio, 121.5 on a VHF radio.
What comes on the guard shows in red.
There is no guard watch in FM.
Talking on the guard is kept for administrators.

**Duration.**
A transmission is cut after a maximum duration, recalled under the radios.
The number of transmissions per minute is also limited, except for administrators; beyond it, the page shows « Trop d'émissions en une minute, patientez un peu. » (too many transmissions in a minute, wait a little).

**Recording.**
On a server that records its radios, what you say from the website is recorded too, like the pilots' voices: see [Radio recording](radio-recording.en.md).

## Following a pilot {#follow}

The **Suivre un pilote** (follow a pilot) list gives the pilots connected to SRS, sorted in Bleus, Rouges and Autres (blue, red, others).
Pick a pilot: your radios take his frequencies, and follow his frequency changes.
The coalition switches to his.

Changing a radio by hand stops the following; so does the **Ne plus suivre** (stop following) button.
When the pilot leaves SRS, the following stops and the page says so.

## Sending a text-to-speech message {#tts}

Two forms send a text read by a synthetic voice:

- **the form at the top of the Message radio page**: a DCS server, one or more frequencies (10 at most), a coalition, the text (1,000 characters at most) and the voice;
- **the Synthèse button of each radio**, once connected: it sends the text on that radio's frequency.

Every message is logged with its author.
The number of messages per minute is limited the same way; beyond it, the page shows « Trop de messages, réessayez dans une minute. » (too many messages, try again in a minute).
The « Émettre aussi sur la garde » (also transmit on the guard) option is kept for administrators.

## Radio from the map {#map-radio}

On the [website map](../mission-maker/persistent-campaign/site-map.en.md), the headset among the tools opens the radio of the **map's server**, whether it runs a campaign or another mission.

1. Click the headset.
2. Click **Se connecter**.
3. Tune the radios as on the radio page, then **Appliquer**.

![The radio opened by the map's headset: the pilot who talks on radio 1 has a green halo on the map](../assets/img/pilot/web-radio-map.jpg)

The panel closes and opens again without cutting the radio.
A dot on the headset shows the state: green when the radio is connected, red while you transmit.
When the radio already listens to another server (picked on the radio page), the panel offers to switch to the map's.

**The pilot who talks.**
As long as the radio listens to the map's server, the pilot it hears gets a halo and a microphone on the map in the radio's colour (see [One colour per radio](#colours)), red on the guard.
Heard on two radios, he gets two rings, one per colour, the lower radio number's inside.
Only the tuned frequencies are heard; the SRS name must be the pilot's name in DCS.

**The Radio button of a map object.**
As long as the radio listens to the map's server, the coordinates panel of some objects offers a **Radio** button.
On a server's live map, only the players' aircraft have one.

| Object clicked | Button | What it does |
|---|---|---|
| an airfield | Radio: this airfield's VHF | tunes the selected radio to the airfield's VHF frequency |
| a player's aircraft | Radio: follow this pilot | follows that pilot in SRS (see [Following a pilot](#follow)); when he is not in SRS, tunes the selected radio to his flight's UHF |
| a tanker or an AWACS | Radio: its frequency | tunes the selected radio to that aircraft's frequency |

The button tunes the radio at once, with no Appliquer, once the added radios have been applied.
It is refused during a transmission.
A message says what was done, or why nothing was: for instance, no VHF frequency known for that airfield, or a pilot missing from SRS whose flight channel the mission does not publish.
The flight UHF of a pilot missing from SRS is only found with the [map's real time](../mission-maker/persistent-campaign/site-map.en.md#realtime) on: without it, the map does not know his aircraft's name.

## Limits {#limits}

- **One session per person.** Opening the radio in a second tab closes the first one (« La radio a été ouverte dans un autre onglet. », the radio was opened in another tab).
- **Limited seats.** The number of listeners is capped, per server and in total; beyond it, the page answers « Trop d'auditeurs sur la radio en direct : réessayez plus tard. » (too many listeners on the live radio: try again later).
- **Ten radios at most.**
- **A session lasts 2 hours at most**; the page then reconnects by itself.
- **No listening outside the radio pages**: moving to another page of the site cuts the radio, except between the Message radio page and the map.
- **The radio page is in French only**, even when the map is in English.
- **A radio ban** cuts the current session at once.
  A removed role only takes effect at the next reconnection, 2 hours later at most.

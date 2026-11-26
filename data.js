/* Mock data shaped like the Neon table fr_books (id,title,author,genre,tags,blurb,reads,status,rating,is_short,cover).
   Replace FR.load() with an API call later; the UI only reads window.FR.books. */
(() => {
  const R = (s, i) => {
    const [title, author, genre, tags, blurb, reads, status, rating, short] = s.split('|');
    return { id: 'm' + i, title, author, genre, tags: tags.split(','), blurb, reads: +reads, status, rating: +rating, is_short: short === 's', cover: null };
  };
  const real = [
    ['The Duchess of Elmwood|Amara Okafor|Romance|Historical,Slow Burn|A forged title, a cold duke, and one winter that rewrites every promise.|1840000|Ongoing|9.6', 'book1'],
    ['Neon Hearts of Lagos|Tola Adeyemi|Urban|Thriller,Nightlife|After midnight in Lagos, a DJ learns her biggest fan is her biggest threat.|1290000|Ongoing|9.4', 'book2'],
    ['Beneath a Violet Sky|Nia Bellamy|Fantasy|Magic,Found Family|The last star-reader hides in a village that forgot the sky had a voice.|960000|Completed|9.5', 'book3'],
    ['Letters from the Library|Ruth Eze|Mystery|Cozy,Secrets|Every returned book hides a note. Tonight the notes begin to name her.|702000|Ongoing|9.2', 'book4'],
    ['Whisper of the Pines|Lena Marlowe|Fantasy|Forest,Slow Burn|The forest has rules. She broke the first one on purpose.|655000|Ongoing|9.1', 'book5'],
    ['Crown of Salt & Rain|Zara Idowu|Fantasy|Epic,Royal|A queen with no army sails the storm coast to win back her sea.|540000|Updated just now|9.3', 'book6'],
    ['The Road Back to You|Kemi Bassey|Romance|Second Chance,Road Trip|Ten years later, one long drive and a dead phone put them back in one car.|318000|Completed|9.0', 'book7'],
    ['Heartbeats After Dark|Dayo Mensah|Romance|Sweet Love,Medical|Night-shift doctor. Day-shift heart. Neither plans to fall.|254000|Ongoing|8.9', 'book8'],
  ].map(([s, c], i) => ({ ...R(s, 'r' + i), id: 'b' + (i + 1), cover: '/img/' + c + '.webp' }));

  const rest = `Luna Without a Pack|Marisol Vane|Werewolf|Rejected Mate,Alpha|Rejected on the night of her shift, she builds a pack of her own.|820000|Ongoing|9.5
The Alpha's Moonlit Bargain|Ife Rowan|Werewolf|Contract,Slow Burn|He needs a mate for one season. She needs a way out of her debt.|610000|Ongoing|9.3
Silver Ridge Heir|Casper Dunn|Werewolf|Royal,Revenge|The pack's lost heir returns with a name nobody dares say aloud.|402000|Updated just now|9.1
Howl for the Midnight Queen|Adaeze Cole|Werewolf|Mate Bond,Fated|Born without a wolf, chosen by the moon, hunted by her own blood.|365000|Completed|9.0
Wolf Moon Contract|T. L. Hart|Werewolf|Fake Dating,Humor|One fake engagement. One full moon. Zero chance this stays pretend.|158000|Ongoing|8.8
The Runt Who Rose|Mina Okoye|Werewolf|Underdog,Strong Heroine|They called her runt. Tonight every wolf in the valley kneels.|97000|Ongoing|8.7
Don's Reluctant Bride|Vera Lund|Mafia|Arranged Marriage,Dark Romance|A treaty needs a wedding. The bride was never asked.|690000|Ongoing|9.4
Velvet & Vendetta|Ruben Castle|Mafia|Revenge,Enemies to Lovers|He destroyed her family. She is the only one who can destroy him back.|455000|Completed|9.2
The Consigliere's Daughter|Sade Marlow|Mafia|Loyalty,Betrayal|Raised to keep secrets, she finds the one that will burn the house down.|288000|Ongoing|9.0
Kiss the Kingpin Goodbye|Nora Vance|Mafia|Second Chance,Thriller|She faked her death to leave him. He found her on the second day.|120000|Updated just now|8.9
Black Ledger Hearts|Idris Bello|Mafia|Slow Burn,Antihero|An accountant, a ledger, and a man who needs both to disappear.|74000|Ongoing|8.6
Marked by the Mob Boss|J. K. Ayo|Mafia|Possessive,Forbidden|One wrong delivery and she is the only witness he cannot let go.|52000|Ongoing|8.5
The CEO's Pretend Wife|Lola Prince|Romance|Billionaire,Fake Dating|A contract marriage with strict rules. He broke rule one in a week.|402000|Ongoing|9.1
Love Letters to a Stranger|Paige Holloway|Romance|Sweet Love,Letters|A misdelivered letter starts a year of writing to the wrong person.|210000|Completed|9.2
Second Chance at Sunset Bay|Joy Eboh|Romance|Small Town,Second Chance|She came home to sell the house. He came back to keep her from it.|132000|Ongoing|8.8
The Dragon Heir's Apprentice|Kofi Nuru|Fantasy|Dragons,Academy|Apprenticed to the realm's last dragon, she learns what it eats.|240000|Ongoing|9.0
Ash and Ember Court|Rhea Voss|Fantasy|Court Intrigue,Magic|Every ember in the palace answers to one queen. None of them to her.|141000|Ongoing|8.9
A Thousand Tides|Sola Adewale|Fantasy|Sea,Quest|The map is drawn in tides. The tide is turning.|66000|Completed|8.7
Rooftop Season|Maya Kline|YA/Teen|Coming of Age,Friendship|Last summer before college, one rooftop, and four secrets.|310000|Completed|9.1
The Girl Who Fixed Everything|Ada Nwosu|YA/Teen|School,Sweet Love|Class president, fixer of problems. Her own was the new kid.|188000|Ongoing|8.9
Ice Rink Rules|Cruz Bennett|YA/Teen|Sports,Rivals|Rule one: never date the rival goalie. Rule two: see rule one.|120000|Updated just now|8.8
Dear Future Me|Tobi Alade|YA/Teen|Time Capsule,Heartfelt|A time capsule opens ten years early and answers back.|88000|Ongoing|9.0
Greywatch Academy|Elena Frost|YA/Teen|Academy,Mystery|The scholarship came with one condition: never go to the east wing.|61000|Ongoing|8.7
Pass Notes|Chuka Obi|YA/Teen|Humor,Friends to Lovers|Twelve classes, one notebook, and a handwriting she would know anywhere.|43000|Completed|8.6
Haunted by Her Heir|Selene Park|Paranormal|Ghost,Romance|The ghost in the manor wants the new owner gone. Or kept.|230000|Ongoing|9.0
The Vampire's Sunday Wife|Marguerite Day|Paranormal|Vampire,Slow Burn|He only comes out for dinner. She only cooks to keep him alive.|178000|Ongoing|9.1
Witch of Willow Lane|Bria Hale|Paranormal|Witch,Cozy|Her tea shop is perfectly normal, except for the customers.|133000|Completed|8.9
Bound to the Night Court|Orla Quinn|Paranormal|Fae,Bargain|One bargain with the Night Court. She read the fine print too late.|91000|Ongoing|8.8
The Siren on Pier Nine|Ngozi Ward|Paranormal|Siren,Mystery|Dock workers keep vanishing. The only singer in town says it is not her.|57000|Ongoing|8.6
Graveyard Shift Romance|Theo Ashby|Paranormal|Humor,Undead|Night watchman. Day-walking ghost. A very awkward HR matter.|34000|Updated just now|8.5
Rooftop CEO|Femi Adaramola|Urban|Billionaire,Comedy|Mistaken for the delivery guy, he decided not to correct her.|290000|Ongoing|9.0
Lagos After Rain|Bisi Cole|Urban|City Life,Sweet Love|Two umbrellas, one bus stop, and a storm neither expected.|172000|Completed|9.1
Her Boss, My Brother|Cleo Strand|Urban|Office,Secret|Her new boss is the brother she has not spoken to in nine years.|110000|Ongoing|8.8
The Landlord Downstairs|Remi Fashola|Urban|Slice of Life,Slow Burn|Rent is late. So is the courage to knock on his door.|62000|Ongoing|8.7
Studio 5 Secrets|Anita Roe|Urban|Music,Dream|A producer, a ghostwriter, and the song that was never hers.|40000|Ongoing|8.6
The Quiet House on Elm|Hollis Reed|Mystery|Thriller,Suspense|Seven neighbours, one new tenant, and a body nobody reported.|202000|Ongoing|9.1
Murder at the Book Club|Ife Lawal|Mystery|Cozy,Whodunit|Chapter nine was supposed to be fiction.|144000|Completed|9.0
Case 404: Missing Heiress|Jun Seo|Mystery|Detective,Heiress|The heiress left a trail. The trail has been edited.|83000|Ongoing|8.8
The Last Train to Abuja|Uche Mbah|Mystery|Thriller,Journey|Eleven passengers. One empty seat that is not empty.|59000|Ongoing|8.7
Salt Cellar Secrets|Marit Holm|Mystery|Cozy,Island|A lighthouse keeper's log has two handwritings.|31000|Updated just now|8.5
Seven Days to Say Sorry|Gift Amadi|Romance|Tragic Love,Heartfelt|A week in a hospital, one long-delayed apology.|96000|Completed|9.2|s
The Wedding I Skipped|Kay Lorne|Romance|Runaway Bride,Sweet Love|She ran from the altar. The best man ran after her.|82000|Completed|9.1|s
Midnight Text Message|Dami Eke|Romance|Wrong Number,Slow Burn|One text to the wrong number, answered every night for a month.|71000|Completed|9.0|s
Borrowed Husband|Lux Orwell|Romance|Fake Dating,Comedy|Hired for one dinner party. Still not fired a year later.|54000|Completed|8.9|s
The Last Page of Us|Hana Mori|Romance|Bittersweet,Writers|He wrote the ending before the story started.|40000|Completed|8.8|s
Coffee, No Sugar|Bola Ige|Romance|Cafe,Friends to Lovers|Barista, regular, and a standing order that means something else.|29000|Completed|8.7|s`
    .split('\n').map((l, i) => R(l, i));

  window.FR = {
    books: [...real, ...rest],
    genres: ['Romance', 'Werewolf', 'Mafia', 'Fantasy', 'YA/Teen', 'Paranormal', 'Urban', 'Mystery', 'Short Stories'],
  };
})();

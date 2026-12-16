/// EndShift v3.2 · Philosopher Aphorisms (English / Original Language Only)
library;

import 'dart:math';

class Quote {
  final String text;
  final String author;
  final String? source;
  const Quote(this.text, this.author, {this.source});
}

const List<Quote> quotes = [
  Quote(
    'The limits of my language mean the limits of my world.',
    'Ludwig Wittgenstein',
    source: 'Tractatus 5.6',
  ),
  Quote(
    'Reason is, and ought only to be, the slave of the passions.',
    'David Hume',
    source: 'Treatise of Human Nature',
  ),
  Quote(
    'Life can only be understood backwards; but it must be lived forwards.',
    'Søren Kierkegaard',
    source: 'Journals IV A 164',
  ),
  Quote(
    'All things excellent are as difficult as they are rare.',
    'Baruch Spinoza',
    source: 'Ethics V, Prop. 42',
  ),
  Quote(
    'Cogito, ergo sum.',
    'René Descartes',
    source: 'Principia Philosophiae',
  ),
  Quote(
    'Nothing takes place without sufficient reason.',
    'Gottfried Wilhelm Leibniz',
    source: 'Monadology §32',
  ),
  Quote(
    'The owl of Minerva spreads its wings only with the falling of the dusk.',
    'G. W. F. Hegel',
    source: 'Philosophy of Right',
  ),
  Quote(
    'He who has a why to live for can bear almost any how.',
    'Friedrich Nietzsche',
    source: 'Twilight of the Idols',
  ),
  Quote(
    'Never ask for the meaning of a word in isolation, but only in the context of a proposition.',
    'Gottlob Frege',
    source: 'Die Grundlagen der Arithmetik',
  ),
  Quote(
    'Zu den Sachen selbst! — Back to the things themselves.',
    'Edmund Husserl',
    source: 'Logical Investigations',
  ),
  Quote(
    'Other worlds are other things of the same sort as our world.',
    'David Lewis',
    source: 'On the Plurality of Worlds',
  ),
  Quote(
    'The whole problem with the world is that fools and fanatics are always so certain of themselves, and wiser people so full of doubts.',
    'Bertrand Russell',
  ),
  Quote(
    'To one who has faith, no explanation is necessary. To one without faith, no explanation is possible.',
    'Thomas Aquinas',
  ),
  Quote(
    'Πάντα ῥεῖ — You cannot step into the same river twice.',
    'Heraclitus',
  ),
];

Quote randomQuote([Random? rng]) {
  final r = rng ?? Random();
  return quotes[r.nextInt(quotes.length)];
}

Quote randomQuoteExcluding(Quote exclude, [Random? rng]) {
  final r = rng ?? Random();
  if (quotes.length <= 1) return quotes.first;
  Quote q;
  do {
    q = quotes[r.nextInt(quotes.length)];
  } while (q.text == exclude.text);
  return q;
}

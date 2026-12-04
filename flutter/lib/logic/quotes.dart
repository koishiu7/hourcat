/// 工时娘 · 英文哲学名言（随机轮换）
library;

import 'dart:math';

class Quote {
  final String text;
  final String author;
  const Quote(this.text, this.author);
}

const List<Quote> quotes = [
  Quote('The unexamined life is not worth living.', 'Socrates'),
  Quote('We are what we repeatedly do. Excellence, then, is not an act, but a habit.', 'Aristotle'),
  Quote('The only thing I know is that I know nothing.', 'Socrates'),
  Quote('To be is to be perceived.', 'George Berkeley'),
  Quote('No entity without identity.', 'Willard Van Orman Quine'),
  Quote('Existence precedes essence.', 'Jean-Paul Sartre'),
  Quote('I think, therefore I am.', 'René Descartes'),
  Quote('The limits of my language mean the limits of my world.', 'Ludwig Wittgenstein'),
  Quote('God is that than which nothing greater can be conceived.', 'Anselm'),
  Quote('To be happy, live in the present.', 'Aristotle'),
  Quote('Happiness is the highest good.', 'Aristotle'),
  Quote('The mind is furnished with ideas by experience alone.', 'John Locke'),
  Quote('Man is the measure of all things.', 'Protagoras'),
  Quote('Courage is the first of human qualities.', 'Aristotle'),
  Quote('The unexamined work is not worth doing.', 'Socrates'),
  Quote('Time is the moving image of eternity.', 'Plato'),
  Quote('Virtue is sufficient for happiness.', 'Aquinas'),
  Quote('Nothing exists except atoms and empty space.', 'Democritus'),
];

Quote randomQuote([Random? rng]) {
  final r = rng ?? Random();
  return quotes[r.nextInt(quotes.length)];
}

Quote randomQuoteExcluding(Quote exclude, [Random? rng]) {
  final r = rng ?? Random();
  Quote q;
  do {
    q = quotes[r.nextInt(quotes.length)];
  } while (q.text == exclude.text);
  return q;
}

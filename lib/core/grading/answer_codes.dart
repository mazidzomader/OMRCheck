/// Stored answer value for a question the student left empty.
const int answerBlank = -1;

/// Stored answer value for a question with more than one bubble filled.
const int answerMultiple = -2;

/// Answer-key entries are bitmasks of accepted options (bit `o` = option `o`
/// accepted), so a question can accept more than one answer (FEATURES.md §3.4).

/// Key entry for a question whose answer has not been set (not graded).
const int keyUnset = 0;

/// Key entry for a cancelled question: everyone gets full marks for it.
const int keyCancelled = -1;

int keyOf(int option) => 1 << option;

bool keyAccepts(int key, int answer) => key > 0 && answer >= 0 && (key >> answer) & 1 == 1;

bool keyIsSet(int key) => key != keyUnset;

/// Accepted options of [key], in order.
List<int> acceptedOptions(int key) => [
  if (key > 0)
    for (var o = 0; o < 31; o++)
      if ((key >> o) & 1 == 1) o,
];

/// Converts a pre-bitmask key entry (option index, -1 unset) to a mask.
int keyFromLegacy(int v) => v < 0 ? keyUnset : keyOf(v);

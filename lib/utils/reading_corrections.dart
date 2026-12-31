// Edition decisions for Dalail al-Khayrat and Hizb ul Azam.
// The original source text stays intact. Keep the Saturday title (PDF 98)
// and Thursday's four invocations (PDF 210) in both scripts.
String correctedReading(String slug, String html) {
  final content = _reviewedReading(slug, html);
  final rules = _book[slug];
  if (rules == null) return content;
  var result = content;
  bool unique(String s) {
    final pos = result.indexOf(s);
    return pos != -1 && pos == result.lastIndexOf(s);
  }

  // Change the paired Roman and Arabic readings together. Skip a pair when
  // the content provider has changed its wording or duplicated a paragraph.
  for (final (ar, nextAr, roman, nextRoman) in rules) {
    if (!unique(ar) || (roman.isNotEmpty && !unique(roman))) continue;
    result = result.replaceFirst(ar, nextAr);
    if (roman.isNotEmpty) result = result.replaceFirst(roman, nextRoman);
  }
  return result;
}

const _book = <String, List<(String, String, String, String)>>{
  "app-first-part-monday": [
    // PDF p. 23, comparison 4
    (
      "الْأَعْلَامِ وَنَاعِرَاتِ الْأَحْكَامِ",
      "الْأَعْلَامِ وَنَائِرَاتِ الْأَحْكَامِ",
      "wa nāʿīratil aḥkāmi",
      "wa nāʾirātil aḥkāmi",
    ),
    // PDF p. 23, comparison 5
    (
      "الدِّيْنِ وَبَاعِثُكَ نِعْمَةً",
      "الدِّيْنِ وَبَعِيثُكَ نِعْمَةً",
      "",
      "",
    ),
    // PDF p. 28, comparison 11
    (
      "جَمِيْعِ نَبِيِّيْنَا وَالْمُرْسَلِيْنَ وَالْمَلَائِكَتِكَ وَالْمُقَرَّبِيْنَ وَجَمِيْعِ",
      "جَمِيْعِ النَّبِيِّينَ وَالْمُرْسَلِينَ وَالْمَلَائِكَةِ الْمُقَرَّبِينَ وَجَمِيْعِ",
      "jamīʿin nabiyyina wal mursālīna Wal malāʾikatika wal muqarrabīna",
      "jamīʿin nabiyyīna wal mursalīna wal malāʾikatil muqarrabīna",
    ),
  ],
  "app-tuesday-dalail-al-khayrat": [
    // PDF p. 40, comparison 18
    ("صَاحِبِ الْهَيْبَةِ ❁", "صَاحِبِ الْهِرَاوَةِ ❁", "", ""),
    // PDF p. 45, comparison 20
    (
      "اللَّهُمَّ صَلِّ عَلَى سَيِّدِنَا مُحَمَّدٍ وَسَلِّمْ عَلَيْهِ وَجْزِهِ عَنَّا مَا هُوَ أَهْلُهُ حَبِيبُكَ (٣ مَرَّاتٍ)",
      "اللَّهُمَّ صَلِّ عَلَى حَبِيبِكَ (٣ مَرَّاتٍ)",
      "Allahumma ṣalli ʿalā Sayyidinā Muḥammadin wa ṣallam ʿalayhi wajzihi ʿannā mā huwa ahluhu ḥabībuka ﴾3 times﴿",
      "Allahumma ṣalli ʿalā ḥabībika ﴾3 times﴿",
    ),
  ],
  "app-thursday-dalail-al-khayrat": [
    // PDF p. 64, comparison 26
    ("❁ وَأَشْيَرُ الْأَنْبِيَاءِ", "❁ وَأَسْيَرُ الْأَنْبِيَاءِ", "", ""),
    // PDF p. 64, comparison 27
    (
      "وَنُورُهُ أَظْهَرُ أَنْوَارِ",
      "وَنُورُهُ أَزْهَرُ أَنْوَارِ",
      "nūruhu aẓharu anwāril",
      "nūruhu azharu anwāril",
    ),
  ],
  "app-friday-dalail-al-khayrat": [
    // PDF p. 79, comparison 32
    ("عَدَدَ ضَرَائِبِ الْمِيَاهِ", "عَدَدَ اضْطِرَابِ الْمِيَاهِ", "", ""),
    // PDF p. 79, comparison 33
    (
      "عَلَىٰ أَدِيدِ أَرْضِكَ",
      "عَلَىٰ جَدِيدِ أَرْضِكَ",
      "ʿalā adīdi arḍika",
      "ʿalā jadīdi arḍika",
    ),
  ],
  "app-sunday-dalail-al-khayrat": [
    // PDF p. 111, comparison 43
    (
      "وَالرَّوَاحُ وَتُقَلِّدَتِ الصِّفَاحُ",
      "وَالرَّوَاحُ وَتُقُلِّدَتِ الصِّفَاحُ",
      "",
      "",
    ),
    // PDF p. 111, comparison 44
    (
      "الصِّفَاحُ وَعُتُقِلَتِ الرِّمَاحُ",
      "الصِّفَاحُ وَاعْتُقِلَتِ الرِّمَاحُ",
      "",
      "",
    ),
  ],
  "app-dua-of-completion": [
    // PDF p. 131, comparison 53
    (
      "وَاجْعَلْ طَاعَتَكَ شُغْلَنَا ❁",
      "وَاجْعَلْ بِطَاعَتِكَ اشْتِغَالَنَا ❁",
      "wajʾal biṭāʿatikash tighālanā",
      "wajʿal biṭāʿatikashtighālanā",
    ),
  ],
  "app-hizbu-l-azam-saturday": [
    // PDF p. 135, comparison 54
    (
      "٢:١٢٧﴾ ❁ ﴿وَتُبْ عَلَيْنَا إِنَّكَ أَنْتَ التَّوَّابُ الرَّحِيمُ﴾ ﴿قُرْآن ٢:١٢٨﴾ ❁ ﴿رَبَّنَا آتِنَا",
      "٢:١٢٧﴾ ❁ ﴿رَبَّنَا آتِنَا",
      "02:127﴿ <br>❁ ﴾Wa Tub ‘Alaynā ‘Innaka ‘Anta t-Tawwābu r-Rahīm﴿ ﴾Qur’ān 02:128﴿ <br>❁ ﴾Rabbanā ‘Ātinā",
      "02:127﴿ <br>❁ ﴾Rabbanā ‘Ātinā",
    ),
    // PDF p. 139, comparison 56
    (
      "رَبِّ إِنِّي مَسَّنِيَ الضُّرُّ",
      "أَنِّي مَسَّنِيَ الضُّرُّ",
      "Rabbi ﴾‘Annī Massanī",
      "﴾‘Annī Massanī",
    ),
  ],
  "app-hizbu-l-azam-tuesday": [
    // PDF p. 174, comparison 57
    (
      "بِنَاصِيَتِي، وَاجْعَلْ لِلْإِسْلَامِ مُنْتَهَى",
      "بِنَاصِيَتِي، وَاجْعَلِ الْإِسْلَامَ مُنْتَهَى",
      "waj’aa’l l-‘islama",
      "wajʿali l-islāma",
    ),
    // PDF p. 175, comparison 58
    (
      "وَارْفَعْ دَرَجَاتِي، وَتَقَبَّلْ",
      "وَارْفَعْ دَرَجَتِي، وَتَقَبَّلْ",
      "wa-rfa’ darajati",
      "warfaʿ darajatī",
    ),
    // PDF p. 175, comparison 59
    (
      "مَا أُوتِي، وَخَيْرَ مَا أُعَافَى، وَخَيْرَ",
      "مَا آتِي، وَخَيْرَ مَا أَفْعَلُ، وَخَيْرَ",
      "khayra ma ‘ati, wa khayra ma ‘afa’lu",
      "khayra mā ātī, wa khayra mā afʿalu",
    ),
    // PDF p. 177, comparison 61
    (
      "وَخَيْرَ أَعْمَالِي خَوَاتِمَهَا، وَخَيْرَ",
      "وَخَيْرَ عَمَلِي خَوَاتِمَهُ، وَخَيْرَ",
      "wa khayra a’mali khawatimahu",
      "wa khayra ʿamalī khawātimahu",
    ),
    // PDF p. 177, comparison 62
    (
      "أَسْأَلُكَ غِنًى وَغِنَى",
      "أَسْأَلُكَ غِنَايَ وَغِنَى",
      "ghinaya wa ghina mawlaya",
      "ghināya wa ghinā mawlāya",
    ),
    // PDF p. 178, comparison 64
    (
      "لَا يُؤَاخِذُنَا بِالْجَرِيرَةِ",
      "لَا يُؤَاخِذُ بِالْجَرِيرَةِ",
      "la yu‘akhidhuna bij-jareerati",
      "lā yuʾākhidhu bil-jarīrati",
    ),
    // PDF p. 178, comparison 66
    (
      "يَا أَعْظَمَ الْعَافِينَ، يَا",
      "يَا عَظِيمَ الْعَفْوِ، يَا",
      "ya a’zima l-a’fwi",
      "yā ʿaẓīma l-ʿafwi",
    ),
    // PDF p. 178, comparison 67
    (
      "يَا أَعْظَمَ الْمُنَّى، يَا",
      "يَا عَظِيمَ الْمَنِّ، يَا",
      "ya a’zima l-manni",
      "yā ʿaẓīma l-manni",
    ),
    // PDF p. 179, comparison 68
    (
      "وَأَنْ تُؤْتِيَنَا رَغْبَتَنَا",
      "وَأَنْ تُعْطِيَنَا رَغْبَتَنَا",
      "tu’tiyana raghbatana",
      "tuʿṭiyanā raghbatanā",
    ),
    // PDF p. 181, comparison 71
    (
      "تُجِيرُ بَيْنَ الْبِحَارِ أَنْ تُجِيرَنِي",
      "تُجِيرُ بَيْنَ الْبُحُورِ أَنْ تُجِيرَنِي",
      "bayna l-buh’ur",
      "bayna l-buḥūri",
    ),
    // PDF p. 183, comparison 77
    (
      "الْمُعْتَرِفُ بِذَنْبِي، أَسْأَلُكَ",
      "الْمُعْتَرِفُ بِذَنْبِهِ، أَسْأَلُكَ",
      "l-mu’tarfu bi-dhanbi,",
      "l-muʿtarifu bi-dhanbihi,",
    ),
    // PDF p. 186, comparison 80
    (
      "وَإِذَا أَقَرَّتْ عُيُونُ أَهْلِ",
      "وَإِذَا أَقْرَرْتَ أَعْيُنَ أَهْلِ",
      "‘aqrart ‘aa’yun ‘a‘hla d-dunya",
      "aqrarta aʿyuna ahli d-dunyā",
    ),
    // PDF p. 186, comparison 82
    (
      "شَرِّ الْعَامَيَيْنِ السَّيْلِ وَالْبَعِيرِ السَّوْءِ ❁",
      "شَرِّ الْأَعْمَيَيْنِ السَّيْلِ وَالْبَعِيرِ الصَّؤُولِ ❁",
      "l-‘aa’mayayni s-sayli wal ba’eeri s-sau’l",
      "l-aʿmayayni s-sayli wal-baʿīri ṣ-ṣaʾūli",
    ),
    // PDF p. 187, comparison 86
    (
      "أللّهُمَّ عَافِنِي فَإِنَّكَ عَفُوٌّ كَرِيمٌ",
      "أللّهُمَّ اعْفُ عَنِّي فَإِنَّكَ عَفُوٌّ كَرِيمٌ",
      "Allāhumma ‘aa’fu a’nni fa ‘innaka a’fuwwun karimun",
      "Allāhumma ʿfu ʿannī fa innaka ʿafuwwun karīmun",
    ),
  ],
  "app-hizbu-l-azam-wednesday": [
    // PDF p. 201, comparison 92
    (
      "مَا آتَيْتَنِي فَإِنَّهُ لَا نَازِعَ لِمَا آتَيْتَ وَلَا",
      "مَا أَعْطَيْتَنِي فَإِنَّهُ لَا نَازِعَ لِمَا أَعْطَيْتَ وَلَا",
      "mā &#8216;ā&#8217;taytanī fa &#8216;innahu lā nazi&#8217;a limā &#8216;ā&#8217;tayta",
      "mā aʿṭaytanī fa innahu lā nāziʿa limā aʿṭayta",
    ),
  ],
  "app-hizbu-l-azam-thursday": [
    // PDF p. 202, comparison 93
    (
      "غِنَى الْأَهْلِ وَالْمَالِ وَأَعُوذُ",
      "غِنَى الْأَهْلِ وَالْمَوْلَى وَأَعُوذُ",
      "ghina l-&#8216;ahli wal mali",
      "ghinā l-ahli wal-mawlā",
    ),
  ],
};

// Reading corrections for the 1.1.0 WordPress layout. No writes to WordPress.
// Each edit needs a unique local match on its original page. All offsets refer
// to the original response so neighboring corrections cannot shift one another.
String _reviewedReading(String slug, String html) {
  if (slug == 'app-hizbu-l-azam-wednesday') {
    return _wednesday(html);
  }
  final rules = _bySlug[slug];
  if (rules == null) return html;
  final edits = <(int, int, String)>[];
  for (final rule in rules) {
    final (context, offset, length, replacement) = rule;
    final start = html.indexOf(context);
    if (start == -1 || html.lastIndexOf(context) != start) continue;
    edits.add((start + offset, length, replacement));
  }
  if (edits.isEmpty) return html;
  edits.sort((a, b) => a.$1.compareTo(b.$1));
  final result = StringBuffer();
  int previous = 0;
  for (final (start, length, value) in edits) {
    if (start < previous) return html;
    result.write(html.substring(previous, start));
    result.write(value);
    previous = start + length;
  }
  result.write(html.substring(previous));
  return result.toString();
}

// The Wednesday page included Tuesday after its own final dua. Match the
// entire two known suffixes, including the end of Wednesday and closing tags.
// A change to either suffix leaves BOTH versions intact for a fresh review.
String _wednesday(String html) {
  final latin = html.indexOf(_latinTail);
  final arabic = html.indexOf(_arabicTail);
  if (latin < 0 ||
      arabic < latin + _latinTail.length ||
      html.lastIndexOf(_latinTail) != latin ||
      html.lastIndexOf(_arabicTail) != arabic)
    return html;
  return html
      .replaceFirst(_arabicTail, _arabicEnd, arabic)
      .replaceFirst(_latinTail, _latinEnd, latin);
}

// Original context, UTF-16 offset and length within it, replacement text.
const _bySlug = <String, List<(String, int, int, String)>>{
  "app-first-part-monday": [
    // 12
    ("لَا نَقِضَاءَ لَهَا", 4, 9, "انْقِضَاءَ"),
    // 10
    ("بَيْتِهِ وَأَصْحَارِهِ وَأَنْصَارِهِ", 9, 13, "وَأَصْهَارِهِ"),
    // 9
    ("اللّٰهُمَّ بَعَثْهُ مَقَامًا", 11, 8, "ابْعَثْهُ"),
    // 8
    (
      "وَالنَّبِيِّيْنَ وَالصِّدِّقِيْنَ وَالشُّهَدَاءِ",
      17,
      16,
      "وَالصِّدِّيقِينَ",
    ),
    // 7
    ("نُوْرَهُ وَجْزِهِ مِنْ", 9, 8, "وَاجْزِهِ"),
    // 6
    ("عَدْنِكَ وَجْزِهِ مُضَاعَفَاتِ", 9, 8, "وَاجْزِهِ"),
    // 3
    ("وَأَبْهَجَ مُضِيحَاتِ الْأَعْلَامِ", 11, 10, "مُوضِحَاتِ"),
    // 2
    ("بَعْدَ هَوْضَةِ الْفِتَنِ", 7, 8, "خَوْضَاتِ"),
    // 1
    ("حُمِّلَ فَضْطَلَعَ بِأَمْرِكَ", 8, 10, "فَاضْطَلَعَ"),
    // Roman
    ("nabiyyīna waṣ ṣiddiqīna wash", 10, 13, "waṣ ṣiddīqīna"),
    // Roman
    ("abhaja muḍiḥātil aʿlāmi", 7, 9, "mūḍiḥātil"),
    // Roman
    ("baʿda hāwḍatil fitani wal", 6, 15, "khawḍātil fitani"),
    // Roman
    ("ḥummila faḍṭalāʿa bi amrika", 8, 9, "faḍṭalaʿa"),
  ],
  "app-tuesday-dalail-al-khayrat": [
    // 21
    (
      "إِبْرَاهِيمَ وَسَلِّمْ عَلَيْهِ وَجْزِهِ عَنَّا مَا هُوَ",
      32,
      8,
      "وَاجْزِهِ",
    ),
    // 19
    ("طَيْرُ الْفَلَاحِ ❁ اللَّهُمَّ", 7, 10, "الْفَلَاةِ"),
    // 17
    ("سَيِّدُنَا مَمْحُودٌ وَفِي", 11, 9, "مَحْمُودٌ"),
    // 16
    ("مُحَمَّدٍ زِينَةَ عَرْشِكَ", 10, 7, "زِنَةَ"),
    // 15
    ("تُبَلِّغَنِي آجَالِ مُعَافَى", 13, 6, "أَجَلِي"),
    // 14
    ("مِنْ زَمَانِ هَذَا", 5, 7, "زَمَانِي"),
    // 13
    ("أَسْأَلُكَ الْمِنْ خَيْرِ", 11, 7, "مِنْ"),
    // Roman
    (
      "Sayyidinā Ibrāhīma wa ṣallim ʿalayhi wajhzihi ʿanna",
      10,
      35,
      "Ibrāhīma wa sallim ʿalayhi wajzihi",
    ),
    // Roman
    ("Sayyidunā Mamḥūdun wa fīl", 10, 8, "Maḥmūdun"),
    // Roman
    (
      "ḥatta tuballighani ajāli muʿāffa ❁ Allahumma",
      6,
      26,
      "tuballighanī ajalī muʿāfā",
    ),
    // Roman
    ("r-ḥamni min zamāni hadha Wa iḥdāqil", 8, 16, "min zamānī hādhā"),
    // Roman
    ("inni asʾalukal min khayri", 5, 13, "asʾaluka min"),
  ],
  "app-wednesday-dalail-al-khayrat": [
    // 24
    ("تَفْنَى صَرْمَدًا وَلَا", 8, 9, "سَرْمَدًا"),
    // 23
    ("تُرْضِيَهُمَا وَجْزِهِمَا اللَّهُمَّ", 14, 11, "وَاجْزِهِمَا"),
    // 22
    ("وَعَلَى عَالِهِ وَصَحْبِهِ", 8, 7, "آلِهِ"),
    // Roman
    ("turḍiyahumā wajzi himā Allahumma", 12, 10, "wajzihimā"),
    // Roman
    (
      "qabrihi fil qubūri wa ʿalā ʿālihi wa ṣaḥbihi wa ṣallim ❁ Allahumma",
      8,
      46,
      "fil qubūri wa ʿalā ālihi wa ṣaḥbihi wa sallim",
    ),
  ],
  "app-thursday-dalail-al-khayrat": [
    // 28
    ("ثَوَابَهُ ❁ وَآضِ نُورَهُ", 12, 5, "وَأَضِئْ"),
    // 25
    ("وَالْأَمْوَاتِ ❁ وَتَبِعْ بَيْنَنَا", 17, 8, "وَتَابِعْ"),
    // Roman
    ("thawabahu ❁ wa āḍi nūrahu ❁ wa", 12, 13, "wa aḍiʾ nūrahu"),
    // Roman
    ("amwāt ❁ Wa tabiʿ baynanā wa baynahum", 8, 16, "Wa tābiʿ baynanā"),
  ],
  "app-friday-dalail-al-khayrat": [
    // 35
    ("وَتَكْبِيرِهِمْ وَتَحْلِيلِهِمْ مِنْ", 16, 15, "وَتَهْلِيلِهِمْ"),
    // 34
    (
      "مُضْحِيَةً ❁ وَالْقَمَرُ مُضِيءً ❁ وَالْكَوَاكِبُ مُنِيرَةً",
      25,
      7,
      "مُضِيئًا",
    ),
    // 31
    ("مُحَمَّدٍ زِينَةَ سَبْعِ", 10, 7, "زِنَةَ"),
    // 30
    ("مُحَمَّدٍ زِينَةَ عَرْشِكَ", 10, 7, "زِنَةَ"),
    // 29
    (
      "مُضْحِيَةً ❁ وَالْقَمَرُ مُضِيءً ❁ وَالْكَوَاكِبُ مُسْتَنِيرَةً",
      25,
      7,
      "مُضِيئًا",
    ),
    // Roman
    ("takbīrihim wa taḥlīlihim min", 11, 13, "wa tahlīlihim"),
    // Roman
    ("muḍḥiyatan ❁ Wal qamaru muḍiʾan ❁ Wal", 13, 18, "Wal qamaru muḍīʾan"),
  ],
  "app-saturday-dalail-al-khayrat": [
    // 40
    ("وَالْقَمَرُ مُضِيءً ❁ وَالنَّجْمُ", 12, 7, "مُضِيئًا"),
    // 38
    ("مَا ب السَّمَاءِ", 4, 1, "بَيْنَ"),
    // 37
    ("وَالْقَمَرُ مُضِيءً ❁ وَالْكَوَاكِبُ", 12, 7, "مُضِيئًا"),
    // 36
    ("السَّلَامِ وَجْزِهِ عَنَّا", 11, 8, "وَاجْزِهِ"),
    // Roman
    ("muḍḥiyyatan ❁ wal qamaru muḍīʿan ❁ wa", 14, 18, "wal qamaru muḍīʾan"),
    // Roman
    ("mushriqatan ❁ Wal qamaru muḍīʿan ❁ Wal", 14, 18, "Wal qamaru muḍīʾan"),
  ],
  "app-sunday-dalail-al-khayrat": [
    // 48
    ("الْحَرَامِ ❁ وَجِتَانِبِ الْآثَامِ", 13, 11, "وَاجْتِنَابِ"),
    // 47
    ("وَدَلِيلِكَ ❁ وَصَلِّمْ اللَّهُمَّ", 14, 9, "وَسَلِّمِ"),
    // 46
    ("عَلَيْهِ زِينَةَ عَرْشِكَ", 9, 7, "زِنَةَ"),
    // 45
    ("غَاسِقٌ وَنَهَمَرَ وَادِقٌ", 8, 10, "وَانْهَمَرَ"),
    // 42
    ("وَأَنْ تُؤْطِيَهُ الْوَسِيلَةَ", 7, 10, "تُعْطِيَهُ"),
    // 41
    ("نَفْسِكَ وَزِينَةِ عَرْشِكَ", 9, 9, "وَزِنَةَ"),
    // Roman
    (
      "dalīlika ❁ Wa ṣallimi Allahumma ʿalayhim taslīma",
      11,
      29,
      "Wa sallimi Allahumma ʿalayhim",
    ),
    // Roman
    (
      "kalimātika ❁ Wa an tuʾṭiyahul wasīlata wal",
      13,
      25,
      "Wa an tuʿṭiyahul wasīlata",
    ),
  ],
  "app-monday-last-part-dalail-al-khayrat": [
    // 51
    ("لَا تُصَلِّطَ عَلَيْنَا", 4, 9, "تُسَلِّطَ"),
    // 50
    ("وَالْمُلُوكُ وَالسِّبَاءُ وَالْهَوَامُّ", 13, 12, "وَالسِّبَاعُ"),
    // 49
    ("تُطْلِقَ سِنَانَنَا عِنْدَ", 9, 10, "أَلْسِنَتَنَا"),
    // Roman
    ("Al-Kabīri an lā tuṣalliṭa ʿalaynā", 13, 12, "lā tusalliṭa"),
    // Roman
    ("mulūku wassibāʾu wal", 7, 9, "wassibāʿu"),
    // Roman
    ("❁ An tuṭliqa sinānanā ʿindas", 5, 16, "tuṭliqa alsinatanā"),
  ],
  "app-dua-of-completion": [
    // 52
    ("وَتَقَبَّلْ عَمَالَنَا ❁ وَأَصْلِحْ", 12, 10, "أَعْمَالَنَا"),
    // Roman
    ("❁ Wa taqabbal ʿamālanā ❁ Wa", 5, 17, "taqabbal aʿmālanā"),
  ],
  "app-hizbu-l-azam-saturday": [
    // 55
    ("قُرْآن ٣:١٩١﴾ ❁ ﴿إِنَّكَ مَنْ", 17, 7, "رَبَّنَا إِنَّكَ"),
    // Roman
    ("﴾Innaka Man Tudkhili An-Nāra", 0, 20, "﴾Rabbanā Innaka Man Tudkhili"),
  ],
  "app-hizbu-l-azam-tuesday": [
    // 91
    ("وَاقْضِ عَجَلِي فِي", 8, 7, "أَجَلِي"),
    // 90
    ("دَمًا وَالْعُدَرُ جَمْرًا", 6, 11, "وَالْأَضْرَاسُ"),
    // 89
    ("بِذُرُوفِ الدَّمِ مِنْ", 10, 7, "الدُّمُوعِ"),
    // 88
    ("حَطَّالَتَيْنِ تَسْقِيَانِ الْقَلْبَ", 15, 11, "تَشْفِيَانِ"),
    // 87
    ("عَيْنَيْنِ حَطَّالَتَيْنِ تَسْقِيَانِ", 11, 14, "هَطَّالَتَيْنِ"),
    // 85
    ("أللّهُمَّ لُطْفْ بِي", 10, 6, "الْطُفْ"),
    // 84
    ("أُحِبَّ تَأْجِيلَ مَا", 8, 9, "تَعْجِيلَ"),
    // 83
    ("أَلْقَاكَ، وَأَصِدْنِي بِتَقْوَاكَ", 11, 11, "وَأَسْعِدْنِي"),
    // 81
    ("دُنْيَاهُمْ فَقِرْ عَيْنِي", 12, 6, "فَأَقْرِرْ"),
    // 79
    ("الْقَبْرِ وَوَسْوَاسَةِ الصَّدْرِ", 10, 13, "وَوَسْوَسَةِ"),
    // 78
    ("وَإِلَيْكَ مَعَابِي وَلَكَ", 11, 8, "مَآبِي"),
    // 76
    (
      "إِلَيْهِ وَنَدَعُكَ، وَلَا عَانَكَ عَلَى",
      9,
      25,
      "وَنَذَرُكَ، وَلَا أَعَانَكَ",
    ),
    // 75
    ("بِرَبٍّ يَبِيفُ ذِكْرُهُ", 8, 7, "يَبِيدُ"),
    // 74
    ("نَفْسِي تَرْفَةَ عَيْنٍ", 8, 8, "طَرْفَةَ"),
    // 73
    ("الْفَضْلِ وَالتَّوْلِي، سُبْحَانَ", 10, 12, "وَالطَّوْلِ"),
    // 72
    ("الَّذِي تَأَتَّفَ بِالْعِزِّ", 8, 9, "تَعَطَّفَ"),
    // 70
    ("عَمَلِي فَتَقَرَّرْتُ إِلَى", 8, 13, "افْتَقَرْتُ"),
    // 69
    ("بِهَا عُلْفَتِي، وَتَعْصِمُنِي", 6, 9, "أُلْفَتِي"),
    // 65
    ("وَلَا يَحْتِكُ السِّتْرَ", 6, 8, "يَهْتِكُ"),
    // 63
    (
      "لِذَنْبِي، وَأَسْتَعْهِدُكَ لِمَرَاشِدِ عَمْرِي، وَأَسْتَجِيرُكَ",
      11,
      36,
      "وَأَسْتَهْدِيكَ لِمَرَاشِدِ أَمْرِي",
    ),
    // 60
    ("تُخَالِطُهُ الزُّنُونُ، وَلَا", 12, 10, "الظُّنُونُ"),
    // Roman
    ("daman wal ‘adrasu jamran ❁ Allāhumma", 6, 18, "wal-aḍrāsu jamran"),
    // Roman
    (
      "a’ynayni ‘hattalatayni tasqiyani l-qalbi bi-dhurufi d-dami min",
      9,
      49,
      "haṭṭālatayni tashfiyāni l-qalba bi-dhurūfi d-dumūʿi",
    ),
    // Roman
    ("l-qabri wa waswasata s-sadri wa shatata", 11, 17, "waswasati ṣ-ṣadri"),
    // Roman
    ("bi-Rabbin yabeefu dhikruhu btadaa’nahu,", 10, 16, "yabīdu dhikruhu"),
    // Roman
    ("tukhalituhu z-zununu, wala", 12, 8, "ẓ-ẓunūnu"),
  ],
  "app-hizbu-l-azam-friday": [
    // 97
    ("وَرَأْفَةَ تَهَنُّنِكَ عَلَىٰ", 11, 11, "تَحَنُّنِكَ"),
    // 96
    ("كَمَا تَهَنَّنْتَ عَلَىٰ", 6, 11, "تَحَنَّنْتَ"),
    // 95
    ("اللَّهُمَّ وَتَهَنَّنْ عَلَىٰ", 11, 11, "وَتَحَنَّنْ"),
  ],
  "app-rabbana-duas": [
    // Dua
    (
      "class=\"dua_arabic\">ررَبَّنَآ أَتْمِمْ لَنَا نُورَنَا",
      19,
      24,
      "رَبَّنَآ أَتْمِمْ لَنَا",
    ),
    // Dua
    (
      "class=\"dua_arabic\">ررَبَّنَا اصْرِفْ عَنَّا عَذَابَ",
      19,
      24,
      "رَبَّنَا اصْرِفْ عَنَّا",
    ),
    // Dua
    (
      "class=\"dua_arabic\">رَبَّنَآ ءَمَنَّا فَاغْفِرْ لَنَا",
      19,
      27,
      "رَبَّنَآ ءَامَنَّا فَاغْفِرْ",
    ),
    // Dua
    (
      "class=\"dua_arabic\">رَبَّنَآ ءَتِنَا مِنْ لَدُنْكَ رَحْمَةً",
      19,
      30,
      "رَبَّنَآ ءَاتِنَا مِنْ لَدُنْكَ",
    ),
  ],
  "weekly-awrad": [
    // Dua
    (
      "(الْإِمَامُ) : اللّٰهُمَ بَلِّعْ ثَوِابَمَا قَرَأْنَاهُ وَ نُوْرَمَا تَلَوْنَاهُ",
      15,
      53,
      "اللّٰهُمَّ بَلِّغْ ثَوَابَ مَا قَرَأْنَاهُ وَنُوْرَ مَا",
    ),
  ],
  "wazifa-muharram": [
    // Ashura
    (
      "سُبْحَانَ اللَّـهُ مِلْءَ لْمِيْزَانْ وَمُنْتَهَى الْلْمَ, وَمَبْلَغَ الْرضَا, وَزِنَةُ الْعْرْش, لَا مَلْجَاءَ وَلَا مَنْجَا مِنَ اللهِ اِلَيِ . سُبْحَانَ اللهِ عَدَدَ شَفِيعْ وَالْعَرْشِ, وَعَدَدَ كَلِمَاتِ رَبِّنَا التَامَّاتِ كُلِهَا, أَسْأَلُكَ السَّلَامَةَ, بِرَحْمَتِكَ يَا أَرْحَمَ الرَّاحِمِينْ. وَلَا حَوْلَه وَلَا قُوَّةَ إِلَا بِاللهِ الْعَلِيِ الَْعضِيْمِ. وَهُوَ حَسْبُنَا اللَّـهُ وَنِعْمَ الْوَكِيلُ. نِعْمَ الْمَوْلَىٰ وَنِعْمَ النَّصِيرُ.‌ وَصَل اللهُ عَلَى سَيِّدِنَا مُحَمَّدٍ. وَ عَلَي آلِهِ وَصَحْبِهِ اَجْمَعِينْ",
      0,
      535,
      "سُبْحَانَ اللَّهِ مِلْءَ الْمِيزَانِ وَمُنْتَهَى الْعِلْمِ، وَمَبْلَغَ الرِّضَا، وَزِنَةَ الْعَرْشِ، لَا مَلْجَأَ وَلَا مَنْجَا مِنَ اللَّهِ إِلَّا إِلَيْهِ. سُبْحَانَ اللَّهِ عَدَدَ الشَّفْعِ وَالْوَتْرِ، وَعَدَدَ كَلِمَاتِ رَبِّنَا التَّامَّاتِ كُلِّهَا، أَسْأَلُكَ السَّلَامَةَ بِرَحْمَتِكَ يَا أَرْحَمَ الرَّاحِمِينَ. وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ. وَهُوَ حَسْبِي وَنِعْمَ الْوَكِيلُ. نِعْمَ الْمَوْلَىٰ وَنِعْمَ النَّصِيرُ. وَصَلَّى اللَّهُ عَلَى سَيِّدِنَا مُحَمَّدٍ وَعَلَى آلِهِ وَصَحْبِهِ أَجْمَعِينَ",
    ),
  ],
};

const _latinEnd = " yā&#8217;sim dhā l-jaddi minka l-jadd</p>";
const _latinTail =
    " yā&#8217;sim dhā l-jaddi minka l-jadd<br>Allāhumma bi-i&#8217;lmika l-ghayb wa qudratika a&#8"
    "217;la l-khlaqi, ah&#8217;yini ma a&#8217;limta l-hayata khayran li, wa tawaffani &#8216;idha "
    "a&#8217;limta l-wafata khayran li, wa &#8216;as&#8217;aluka khashyataka fi l-ghaybi wa sh-shad"
    "ati, wa kalimata l-haqqi fi r-rida wal ghdabi, wa &#8216;as&#8217;aluka l-qasda fi l-faqri wal"
    " ghina, wa &#8216;as&#8217;aluka nai&#8217;man la yanfadu, wa &#8216;as&#8217;aluka qurrata a&"
    "#8217;ynin la tanqati&#8217;u, wa &#8216;as&#8217;aluka r-rida bil-qada&#8217;i, wa barda l-a&"
    "#8217;yshi baa&#8217;da l-mawti, wa ladh-dhata n-nazari &#8216;ila wajhika, wa sh-shawqa &#821"
    "6;ila liqa&#8217;ika, wa &#8216;a&#8217;ūdhu bika min darra&#8217;in mudirratin, wa fitnatin m"
    "udillatin ❁ Allāhumma &#8216;innī &#8216;as&#8217;aluka mina l-khayri kullihi a&#8217;jilihi w"
    "a &#8216;aajilihi, ma a&#8217;limtu minhu wama lam &#8216;aa&#8217;lam, wa &#8216;a&#8217;ūdhu"
    " bika mina sh-sharri kullihi, a&#8217;jilihi wa &#8216;aajilihi, ma a&#8217;limtu minhu wama l"
    "am &#8216;aa&#8217;lam, Allāhumma &#8216;innī &#8216;as&#8217;aluka j-jannata wama yuqarribu &"
    "#8216;ilayha min qawlin wa a&#8217;malin, wa &#8216;a&#8217;ūdhu bika mina n-nari wama qarraba"
    " &#8216;ilayha min qawlin wa a&#8217;malin, wa &#8216;as&#8217;aluka &#8216;an taja&#8217;al k"
    "ulla qada&#8217;in li khayran, wa &#8216;as&#8217;aluka ma qadayta li min &#8216;amrin &#8216;"
    "an taja&#8217;al a&#8217;qibatahu rushdan ❁ Allāhumma &#8216;ah&#8217;sin a&#8217;qibatana fi "
    "l-&#8216;umuri kulliha, wa &#8216;ajirna min khizyi d-dunya wa a&#8217;dhabi l-&#8216;akhirah "
    "❁ Allāhumma h&#8217;fazni bil &#8216;islami qa&#8217;iman, wa h&#8217;fazni bil &#8216;islami "
    "qai&#8217;dan, wa h&#8217;fazni bil &#8216;islami raqidaan, wla tushmit bi a&#8217;duwwan wala"
    " h&#8217;asidan ❁ Allāhumma &#8216;innī &#8216;as&#8217;aluka min kulli khayrin khazainuhu biy"
    "adika, wa &#8216;a&#8217;ūdhu bika min sharri ma &#8216;Anta &#8216;akhidhun binasiyatih ❁ All"
    "āhumma &#8216;innī &#8216;as&#8217;aluka i&#8217;shatan naqiyyatan, wa maytatan sawiyyatan, wa"
    " maraddaan ghayra makhziyyin wala fadih&#8217;in ❁ Allāhumma &#8216;innī dae&#8217;efun faqaww"
    "i fi ridaka da&#8217;fi, wakhudh &#8216;ila l-khayri bi-nasiyati, waj&#8217;aa&#8217;l l-&#821"
    "6;islama muntaha ridaya, Allāhumma &#8216;innī dae&#8217;efun faqawwini, wa &#8216;inni dhalee"
    "lun fa &#8216;ai&#8217;zzani, wa &#8216;inni faqirun farzuqni ❁ Allāhumma &#8216;innī &#8216;a"
    "s&#8217;aluka khayra l-mas&#8217;alati, wa khayra d-dua&#8217;i, wa khayra n-najah&#8217;i, wa"
    " khayra l-a&#8217;mali, wa khayra th-thawabi, wa khayra l-h&#8217;ayati, wa khayra l-mamati, w"
    "a thabbitni, wa thaqqil mawazini, wa haqqiq &#8216;imani, wa-rfa&#8217; darajati, wa taqabbal "
    "salawati, wa-ghfir khati&#8217;ati, wa &#8216;as&#8217;aluka d-darajaati l-u&#8217;la mina j-j"
    "annati, Amin ❁ Allāhumma &#8216;innī &#8216;as&#8217;aluka fawatiha l-khayri, wa khawatimahu, "
    "wa jawamia&#8217;hu, wa &#8216;awwalahu, wa &#8216;akhirahu, wa zahirahu, wa batinahu, wa d-da"
    "rajaati l-u&#8217;la mina j-jannati, Amin ❁ Allāhumma wa najjini mina n-nar, wa rzuqni maghfir"
    "atan bil-layli wa n-na&#8217;har wal manzil s-salih mina l-jannati, Amin ❁ Allāhumma &#8216;in"
    "nī &#8216;as&#8217;aluka khalasan min n-nar saliman wa &#8216;an tudkhilani j-jannata &#8216;a"
    "minan ❁ Allāhumma &#8216;innī &#8216;as&#8217;aluka khayra ma &#8216;ati, wa khayra ma &#8216;"
    "afa&#8217;lu, wa khayra ma &#8216;aa&#8217;malu, wa khayra ma batana, wa khayra ma zahara, wa "
    "d-darajaati l-u&#8217;la mina j-jannati, Amin ❁ Allāhumma &#8216;innī &#8216;as&#8217;aluka &#"
    "8216;an tarfa&#8217;a dhikri, wa tada&#8217;a wizri, wa tuslih&#8217;a &#8216;amri, wa tuta&#8"
    "217;hhira qalbi, wa tuh&#8217;assina farji, wa tunawwira li fi qabri, wa taghfira li dhanbi, w"
    "a &#8216;as&#8217;aluka d-darajaati l-u&#8217;la mina j-jannati, Amin ❁ Allāhumma &#8216;innī "
    "&#8216;as&#8217;aluka &#8216;an tubarik fi sam&#8217;i, wafi basari, wafi ruh&#8217;i, wafi kh"
    "alqi, wafi khuluqi, wafi &#8216;a&#8217;hli, wafi mali, wafi hayati, wafi mahyaya, wafi mamati"
    ", wafi a&#8217;mali, Allāhumma wa taqabbal h&#8217;asanati, wa &#8216;as&#8217;aluka d-darajaa"
    "ti l-u&#8217;la mina j-jannati, Amin ❁ Allāhumma j&#8217;aa&#8217;l &#8216;awsa&#8217;a rizqik"
    "a a&#8217;layya i&#8217;nda kibari sinni, wa &#8216;inqita&#8217;i u&#8217;mri, ya man la tara"
    "&#8217;hu l-&#8216;aa&#8217;yhun fi d-dunya, wala tukhalituhu z-zununu, wala yasifuhu l-wasifu"
    "na, wala tughayyiruhu l-h&#8217;awadithu, wala yakhsha d-dawa&#8217;ir, yaa&#8217;lamu mathaqe"
    "ela l-jibali wa maka&#8217;eela l-bih&#8217;ari, wa a&#8217;dada qatri l-&#8216;amtari, wa a&#"
    "8217;dada waraqi l-&#8216;ashjari, wa a&#8217;dada ma &#8216;azlama a&#8217;layhi l-layli wa &"
    "#8216;ashraq a&#8217;layhi n-nahar, wala tuwari minhu sama&#8217;un sama&#8217;an, wala &#8216"
    ";ardun &#8216;ardan, wala bah&#8217;un ma fi qa&#8217;ri&#8217;hi, wala jabalun ma fi wa&#8217"
    ";ri&#8217;hi, &#8216;ij&#8217;aa&#8217;l khayra u&#8217;mri &#8216;akhirahu, wa khayra a&#8217"
    ";mali khawatimahu, wa khayra &#8216;ayyami yawm &#8216;alqaka fihi, ya waliyya l-&#8216;islami"
    " wa &#8216;a&#8217;hli&#8217;hi thabbitni bihi hatta &#8216;alqak ❁ Allāhumma &#8216;innī &#82"
    "16;as&#8217;aluka ghinaya wa ghina mawlaya, Allāhumma ghfir li wa rh&#8217;amni wa &#8216;adkh"
    "ilni l-jannah ❁ Allāhumma j&#8217;aa&#8217;lni saburan, wa j&#8217;aa&#8217;lni shakuran, wa j"
    "&#8217;aa&#8217;lni fi a&#8217;yni sagheeran wafi &#8216;aa&#8217;yunin n-nasi kabeeran ❁ Allā"
    "humma &#8216;innī &#8216;as&#8217;aluka i&#8217;lman nafia&#8217;n wa a&#8217;malan mutaqabbal"
    "an wa rizqan halalan tayyiban ❁ Allāhumma &#8216;innī &#8216;astaghfiruka li-dhanbi, wa &#8216"
    ";asta&#8217;hdeeka li-marashidi &#8216;amri, wa &#8216;astajeeruka min sharri nafsi, wa &#8216"
    ";atubu &#8216;ilayka fa-tub a&#8217;layya &#8216;innaka &#8216;Anta Rabbi, Allāhumma fa-j&#821"
    "7;aa&#8217;l raghbati &#8216;ilayka, wa-j&#8217;aa&#8217;l ghinaya fi sadri, wa barik li fima "
    "razaqtani, wa taqabbal minni &#8216;innaka &#8216;Anta Rabbi, ya man &#8216;azhara j-jamil wa "
    "satara l-qabeeha, ya man la yu&#8217;akhidhuna bij-jareerati wala ya&#8217;htik s-sitra, ya a&"
    "#8217;zima l-a&#8217;fwi, ya h&#8217;asana t-tajawuzu, ya wasi&#8217;a l-maghfirati, ya basita"
    " l-yadayni bir-rahmati, ya sahiba kulli najwa, ya muntaha kulli shakwa, ya karima s-safh&#8217"
    ";i, ya a&#8217;zima l-manni, ya mubtadi&#8217;a n-ni&#8217;ami qabla stih&#8217;qaqi&#8217;ha,"
    " ya Rabbana wa ya Sayyidana wa ya Mawlana wa ya ghayata raghbatina, &#8216;as&#8217;aluka ya A"
    "llah &#8216;an la tashwi khalqi bin-nar ❁ Allāhumma &#8216;innī &#8216;as&#8217;aluka min fadl"
    "ika wa rahmatika fa &#8216;innahu la yamlikuha &#8216;illa &#8216;Anta, Allāhumma &#8216;ah&#8"
    "217;santa khalqi fa &#8216;ah&#8217;sin khuluqi, Rabbi ghfir wa rh&#8217;am wa &#8216;hdini s-"
    "sabeela l-&#8216;aqwam ❁ Allāhumma Rabba n-nabbiyyi Muhammadin salla Llāhu Ta&#8217;aala &#821"
    "6;alayhi wa-sallam ghfir li dhanbi wadh&#8217;hib ghayza qalbi wa &#8216;ajirni min mudillati "
    "l-fitan ma ah&#8217;yaytana, Allāhumma rzuqni tayyiban wa staa&#8217;milni tayyiban ❁ Allāhumm"
    "a &#8216;as&#8217;aluka min fuja&#8217;ati l-khayri, wa &#8216;a&#8217;ūdhu bika min fuja&#821"
    "7;ati sh-sharr ❁ Allāhumma &#8216;Anta s-salamu, wa minka s-salamu, wa &#8216;ilayka yau&#8217"
    ";udu s-salamu, &#8216;as&#8217;aluka ya Dha l-Jalali wal &#8216;Ikram &#8216;an tastajeeba lan"
    "a da&#8217;watana wa &#8216;an tu&#8217;tiyana raghbatana wa &#8216;an tughnina &#8216;amman &"
    "#8216;aghnaytahu a&#8217;nna min khalqika, Rabbi qini a&#8217;dhabaka yawma taba&#8217;thu i&#"
    "8217;badaka ❁ Allāhumma khir li wa khtar li ❁ Wa fi s-sah&#8217;eeh&#8217;i kana &#8216;akthar"
    "a dua&#8217;i n-nabiyyi salla Llāhu Ta&#8217;aala &#8216;alayhi wa-sallam: Allāhumma Rabbana &"
    "#8216;aatina fi d-dunya h&#8217;asanatan wafi l-&#8216;akhirati h&#8217;asanatan wa qina a&#82"
    "17;dhaba n-nar ❁ Bismi Llahi a&#8217;la nafsi wa mali wa dini ❁ Allāhumma raddini bi qada&#821"
    "7;ika, wa barik li fima quddira li hatta la &#8216;uhibbu ta&#8217;jeela ma &#8216;akh-kharta "
    "wala ta&#8217;akhira ma a&#8217;jjalt ❁ Allāhumma la a&#8217;ysha &#8216;illa a&#8217;ysha l-&"
    "#8216;akhirah ❁ Allāhumma &#8216;ah&#8217;yini miskinan, wa &#8216;amitni miskinan, wa-h&#8217"
    ";shurni fi zumrati l-masakeen ❁ Allāhumma j&#8217;aa&#8217;lni mina l-ladhina &#8216;idha &#82"
    "16;ah&#8217;sanu stabsharu, wa &#8216;idha &#8216;asa&#8217;u staghfaru ❁ Allāhumma &#8216;inn"
    "ī &#8216;as&#8217;aluka rah&#8217;matan min i&#8217;ndik ta&#8217;hdi bi&#8217;ha qalbi, wa ta"
    "jma&#8217;u biha &#8216;amri, wa talumu bi&#8217;ha sha&#8217;thi, wa tuslih&#8217;u bi&#8217;"
    "ha gha&#8217;ibi, wa tarfau&#8217; bi&#8217;ha sha&#8217;hidi, wa tuzakki bi&#8217;ha a&#8217;"
    "mali, wa tulhimuni bi&#8217;ha rushdi, wa taruddu bi&#8217;ha &#8216;ulfati, wa ta&#8217;simun"
    "i bi&#8217;ha min kulli su&#8217;in ❁ Allāhumma &#8216;aa&#8217;tini &#8216;imanan la yartaddu"
    ", wa yaqinan laysa ba&#8217;dahu kufrun, wa rahmatan &#8216;analu bi&#8217;ha sharafa karamati"
    "ka fi d-dunya wal &#8216;akhirah ❁ Allāhumma &#8216;innī &#8216;as&#8217;aluka l-fawza fi l-qa"
    "da&#8217;i wa nuzula sh-shu&#8217;hada&#8217;i, wa a&#8217;ysha s-sua&#8217;da&#8217;i, wa mur"
    "afaqata l-&#8216;anbiya&#8217;i, wa n-nasra a&#8217;la l-&#8216;aa&#8217;da&#8217;i, &#8216;in"
    "naka samiee&#8217;u d-dua&#8217;i ❁ Allāhumma &#8216;innī &#8216;unzilu bika h&#8217;ajati, wa"
    " &#8216;in qasura ra&#8217;ayi wa dau&#8217;fa a&#8217;mali ftaqartu &#8216;ila rahmatika, fa "
    "&#8216;as&#8217;aluka ya qadiya l-&#8216;umur wa ya shafiya s-sudur kama tujeeru bayna l-buh&#"
    "8217;ur &#8216;an tujeerani min a&#8217;dhabi s-sae&#8217;er wa min da&#8217;wati th-thuburi w"
    "a min fitnati l-qubur ❁ Allāhumma ma qasura a&#8217;n&#8217;hu ra&#8217;ayi wa dau&#8217;fa a&"
    "#8217;n&#8217;hu a&#8217;mali walam tablugh&#8217;hu niyyati wa mas&#8217;alati min khayrin wa"
    "a&#8217;dtahu ah&#8217;adan min khalqika &#8216;aw khayrin &#8216;Anta mu&#8217;tee&#8217;hi a"
    "h&#8217;adan min i&#8217;badika, fa &#8216;inni &#8216;arghabu &#8216;ilayka fi&#8217;hi wa &#"
    "8216;as&#8217;aluka&#8217;hu bi-rahmatika Rabba l-a&#8217;lamin ❁ Allāhumma dha l-h&#8217;abli"
    " sh-shadeedi, wal &#8216;amri r-rasheedi &#8216;as&#8217;aluka l-&#8216;amna yawma l-wae&#8217"
    ";di, wa j-jannata yawma l-khuludi ma&#8217;a l-muqarrabeena sh-shu&#8217;hudi, r-rukkaa&#8217;"
    " s-sujudi, l-mufeena bil-u&#8217;hudi, &#8216;innaka Rahimun Wadudun, &#8216;innak tafa&#8217;"
    "l ma turid ❁ Allāhumma j&#8217;aa&#8217;lni &#8216;hadeena mu&#8217;htadeena, ghayra dalleena "
    "wala mudilleena, silman li-&#8216;awliya&#8217;ik wa h&#8217;arban li-&#8216;aa&#8217;da&#8217"
    ";ik, nuh&#8217;ibbu bi-h&#8217;ubbika man &#8216;ah&#8217;abbaka, wa nua&#8217;adi bi-a&#8217;"
    "dawatika man khalafak ❁ Allāhumma hadha d-dua&#8217;u wa a&#8217;layka l-&#8216;ijabatu, wa ha"
    "dha j-ja&#8217;hdu wa a&#8217;layka t-tuklan ❁ Allāhumma j&#8217;aa&#8217;l li nuran fi qalbi,"
    " wa nuran fi qabri, wa nuran bayna yadayya, wa nuran min khalfi, wa nuran &#8216;an yamini, wa"
    " nuran &#8216;an shimali, wa nuran min fawqi, wa nuran min tahti, wa nuran fi sam&#8217;i, wa "
    "nuran fi basari, wa nuran fi sha&#8217;ri, wa nuran fi bashari, wa nuran fi lah&#8217;mi, wa n"
    "uran fi dami, wa nuran fi i&#8217;zami, Allāhumma &#8216;aa&#8217;zim li nuran, wa &#8216;aa&#"
    "8217;tini nuran, wa j&#8217;aa&#8217;l li nuran, wa zidni nuran, wa zidni nuran, wa zidni nura"
    "n ❁ Subhana l-ladhi taa&#8217;ttafa bil i&#8217;zzi wa qala bihi, Subhana l-ladhi labisa l-maj"
    "da wa takarrama bihi, Subhana l-ladhi la yanbaghi t-tasbiha &#8216;illa lahu, Subhana man ah&#"
    "8217;sa kulla shay&#8217;in bi-i&#8217;lmihi, Subhana dhi l-fadli wat-tawli, Subhana dhi l-fad"
    "li wan-nia&#8217;mi, Subhana dhi l-majdi wal karami, Subhana dhi l-jalali wal &#8216;ikrami ❁ "
    "Allāhumma la takilni &#8216;ila nafsi tarfata a&#8217;ynin wala tanzi&#8217; minni saliha ma &"
    "#8216;aa&#8217;taytani ❁ Allāhumma &#8216;innaka lasta bi-&#8216;ilahin stah&#8217;dathnahu, w"
    "ala bi-Rabbin yabeefu dhikruhu btadaa&#8217;nahu, wala &#8216;alayka shuraka&#8217;u yaqdun ma"
    "&#8217;aka, wala kana lana qablaka min &#8216;ilahin nalja&#8217;u &#8216;ilayhi wa nadharuka,"
    " wala &#8216;aa&#8217;anaka &#8216;alā khalqina &#8216;ahadun fanushrikahu fika, tabarakta wa "
    "ta&#8217;alayta, fa-nas&#8217;aluka la &#8216;ilaha &#8216;illa &#8216;Anta ghfir li ❁ Allāhum"
    "ma &#8216;innaka tasma&#8217;u kalami, wa tara makani, wa ta&#8217;lam sirri wa a&#8217;laniyy"
    "ati, wala yakhfa &#8216;alayka shay&#8217;un min &#8216;amri, wa ana l-ba&#8217;isu l-faqieu l"
    "-mustaghithu l-mustajeeru l-wajilu l-mushfiqu l-muqirru l-mu&#8217;tarfu bi-dhanbi, &#8216;as&"
    "#8217;aluka mas&#8217;alata l-miskini, wa &#8216;abta&#8217;hilu &#8216;ilayka &#8216;ibti&#82"
    "17;hala l-mudhnibi dh-dhaleeli, wa &#8216;adu&#8217;uka dua&#8217;a l-kha&#8217;ifi d-dareeri,"
    " wa dua&#8217;a man khadaa&#8217;ta laka raqbatu&#8217;hu wa fadat laka i&#8217;bratuhu wa dha"
    "lla laka jismu&#8217;hu waraghama laka &#8216;anfa&#8217;hu ❁ Allāhumma la taja&#8217;lni bidu"
    "a&#8217;ika shaqiyyan, wa kun bi ra&#8217;ufan rah&#8217;iman ya khayra l-mas&#8217;uleena way"
    "a khayra l-mu&#8217;teena ❁ Allāhumma &#8216;ilayka &#8216;ashku daa&#8217;f quwwati wa qillat"
    " h&#8217;ilati wa &#8216;hawani &#8216;ala n-nas ya &#8216;arh&#8217;am r-rahimeena, &#8216;il"
    "a man takiluni, &#8216;ila a&#8217;duwwin yataja&#8217;hhamuni &#8216;am &#8216;ila qaribin ma"
    "llaktahu &#8216;amri, &#8216;in lam takun sakhitan &#8216;ilayya fala &#8216;ubali ghayra &#82"
    "16;anna a&#8217;fiyatik &#8216;awsa&#8217; li, &#8216;au&#8217;dhu bi nuri wajhika l-karim l-l"
    "adhi &#8216;ada&#8217;at lahu s-samawatu, wa &#8216;ashraqat lahu z-zulumatu, wa salah&#8217;a"
    " &#8216;alayhi &#8216;amru d-dunya wal &#8216;akhirah &#8216;an tuh&#8217;illa &#8216;alayya g"
    "hadabaka &#8216;aw tunzil &#8216;alayya sakhataka, wa laka l-u&#8217;tba hatta tarda, wala haw"
    "la wala quwwata &#8216;illa bik ❁ Allāhumma waqiyatan ka-waqiyata l-walid ❁ Allāhumma &#8216;i"
    "nna nas&#8217;aluka quluban &#8216;awwa&#8217;hatan mukhbitatan muneebatun fi sabilik ❁ Allāhu"
    "mma &#8216;innī &#8216;as&#8217;aluka &#8216;imanan yubashir qalbi, wa yaqinan sadiqan hatta &"
    "#8216;aa&#8217;lamu &#8216;annahu la yusibuni &#8216;illa ma katabta li wa ridan mina l-mai&#8"
    "217;ashati bima qasamta li ❁ Allāhumma laka l-hamdu kal-ladhi naqulu wa khayran mimma naqulu, "
    "Allāhumma laka salawati wa nusuki wa mah&#8217;yaya wa mamati wa &#8216;ilayka ma&#8217;abi wa"
    " laka Rabbi turathi ❁ Allāhumma &#8216;innī &#8216;au&#8217;dhu bika min a&#8217;dhabi l-qabr "
    "wa waswasata s-sadri wa shatata l-&#8216;amr ❁ Allāhumma &#8216;innī &#8216;as&#8217;aluka min"
    " khayri ma tajee&#8217;u bihi r-riyah&#8217;u, wa &#8216;au&#8217;dhu bika min sharri ma tajee"
    "&#8217;u bihi r-riyah&#8217;u ❁ Allāhumma j&#8217;aa&#8217;lni &#8216;ua&#8217;zzimu shukraka "
    "wa &#8216;ukthiru dhikraka wa &#8216;attabi&#8217;u nasih&#8217;ataka wa &#8216;ahfazu wasiyya"
    "taka ❁ Allāhumma &#8216;inna qulubana wa nawasiyana wa jawarih&#8217;ana biyadika lam tumallik"
    "na min&#8217;ha shay&#8217;an, fa &#8216;idha faa&#8217;lta dhalika bina fakun &#8216;Anta wal"
    "iyyana wa&#8217;hdina &#8216;ila sawa&#8217;i s-sabeel ❁ Allāhumma j&#8217;aa&#8217;l h&#8217;"
    "ubbak &#8216;ah&#8217;abbu l-&#8216;ashya&#8217;i &#8216;ilayya, wa j&#8217;aa&#8217;l khashya"
    "taka &#8216;akhwafa l-&#8216;ashya&#8217;i i&#8217;ndi, waqta&#8217; &#8216;anni hajati d-duny"
    "a bish-shawqi &#8216;ila liqa&#8217;ika, wa &#8216;idha &#8216;aqrart &#8216;aa&#8217;yun &#82"
    "16;a&#8217;hla d-dunya min dunya&#8217;hum faqrir a&#8217;yni min i&#8217;badatik ❁ Allāhumma "
    "&#8216;innī &#8216;au&#8217;dhu bika min sharri l-&#8216;aa&#8217;mayayni s-sayli wal ba&#8217"
    ";eeri s-sau&#8217;l ❁ Allāhumma &#8216;innī &#8216;as&#8217;aluka s-sih&#8217;h&#8217;ata wal "
    "i&#8217;ffata wal &#8216;amanata wa h&#8217;usni l-khuluqi wa r-rida bil qadar ❁ Allāhumma lak"
    "a l-hamdu shukran wa laka l-mannu fadlan ❁ Allāhumma &#8216;innī &#8216;as&#8217;aluka t-tawfe"
    "eqa limah&#8217;abbika mina l-&#8216;aa&#8217;mali, wa sidqa t-tawakkuli &#8216;alayka, wa h&#"
    "8217;usna z-zanni bika ❁ Allāhumma ftah masami&#8217;a qalbi li-dhikrika, wa rzuqni taa&#8217;"
    "taka wa taa&#8217;ta rasulika wa &#8216;amalan bi-kitabika ❁ Allāhumma j&#8217;aa&#8217;lni ak"
    "hshaka ka&#8217;anni &#8216;araka &#8216;abadan hatta &#8216;alqaka, wa &#8216;asi&#8217;dni b"
    "i-taqwaka, wala tushiqini bi-maa&#8217;iyatika, wa khir li fi qada&#8217;ika, wa barik li fi q"
    "adarika hatta la &#8216;uh&#8217;ibbu taa&#8217;jeela ma &#8216;akh-kharta wala ta&#8217;akhir"
    "a ma a&#8217;jjalta, wa-j&#8217;aa&#8217;l ghinaya fi nafsi ❁ Allāhumma ltuf bi fi tayseeri ku"
    "lli a&#8217;sirin fa &#8216;inna tayseeri kulli a&#8217;sirin &#8216;alayka yasirun, wa &#8216"
    ";as&#8217;aluka l-yusra wal mua&#8217;fati fi d-dunya wal &#8216;akhirah ❁ Allāhumma &#8216;aa"
    "&#8217;fu a&#8217;nni fa &#8216;innaka a&#8217;fuwwun karimun ❁ Allāhumma ta&#8217;hhir qalbi "
    "mina n-nifaq, wa a&#8217;mali mina r-riya&#8217;i, wa lisani mina l-kadhibi, wa a&#8217;yni mi"
    "na l-khiyanati, fa &#8216;innaka taa&#8217;lam kha&#8217;inata l-&#8216;aa&#8217;yun wa ma tuk"
    "hfi s-sudur ❁ Allāhumma rzuqni a&#8217;ynayni h&#8217;attalatayni tasqiyani l-qalbi bi-dhurufi"
    " d-dami min khashyatika qabla &#8216;an takuna d-dumu&#8217;u daman wal &#8216;adrasu jamran ❁"
    " Allāhumma a&#8217;fini fi qudratika, wa &#8216;adkhilni fi rah&#8217;matika, waqdi &#8216;aja"
    "li fi taa&#8217;tika, wa-khtim li bi khayri a&#8217;mali, wa-j&#8217;aa&#8217;l thawabahu j-ja"
    "nnah</p>";

const _arabicEnd = " يَعْصِمُ ذَا الْجَدِّ مِنْكَ الْجَدُّ</p>";
const _arabicTail =
    " يَعْصِمُ ذَا الْجَدِّ مِنْكَ الْجَدُّ اللَّهُمَّ بِعِلْمِكَ الْغَيْبِ وَقُدْرَتِكَ عَلَى الْخ"
    "َلْقِ أَحْيِنِي مَا عَلِمْتَ الْحَيَاةَ خَيْرًا لِي وَتَوَفَّنِي إِذَا عَلِمْتَ الْوَفَاةَ خَي"
    "ْرًا لِي وَأَسْأَلُكَ خَشْيَتَكَ فِي الْغَيْبِ وَالشَّهَادَةِ وَكَلِمَةَ الْحَقِّ فِي الرِّضَا"
    " وَالْغَضَبِ وَأَسْأَلُكَ الْقَصْدَ فِي الْفَقْرِ وَالْغِنَى وَأَسْأَلُكَ نَعِيمًا لَا يَنْفَد"
    "ُ وَأَسْأَلُكَ قُرَّةَ عَيْنٍ لَا تَنْقَطِعُ وَأَسْأَلُكَ الرِّضَا بِالْقَضَاءِ وَبَرْدَ الْعَ"
    "يْشِ بَعْدَ الْمَوْتِ وَلَذَّةَ النَّظَرِ إِلَى وَجْهِكَ وَالشَّوْقَ إِلَى لِقَائِكَ وَأَعُوذُ"
    " بِكَ مِنْ ضَرٍّ مُضِرٍّ وَفِتْنَةٍ مُضِلَّةٍ ❁ اللَّهُمَّ إِنِّي أَسْأَلُكَ مِنَ الْخَيْرِ كُ"
    "لِّهِ عَاجِلِهِ وَآجِلِهِ مَا عَلِمْتُ مِنْهُ وَمَا لَمْ أَعْلَمْ وَأَعُوذُ بِكَ مِنَ الشَّرِّ"
    " كُلِّهِ عَاجِلِهِ وَآجِلِهِ مَا عَلِمْتُ مِنْهُ وَمَا لَمْ أَعْلَمْ اللَّهُمَّ إِنِّي أَسْأَل"
    "ُكَ الْجَنَّةَ وَمَا يُقَرِّبُ إِلَيْهَا مِنْ قَوْلٍ وَعَمَلٍ وَأَعُوذُ بِكَ مِنَ النَّارِ وَم"
    "َا قَرَّبَ إِلَيْهَا مِنْ قَوْلٍ وَعَمَلٍ وَأَسْأَلُكَ أَنْ تَجْعَلَ كُلَّ قَضَاءٍ لِي خَيْرًا"
    " وَأَسْأَلُكَ مَا قَضَيْتَ لِي مِنْ أَمْرٍ أَنْ تَجْعَلَ عَاقِبَتَهُ رُشْدًا ❁ اللَّهُمَّ أَحْ"
    "سِنْ عَاقِبَتَنَا فِي الْأُمُورِ كُلِّهَا وَأَجِرْنَا مِنْ خِزْيِ الدُّنْيَا وَعَذَابِ الْآخِر"
    "َةِ ❁ اللَّهُمَّ احْفَظْنِي بِالْإِسْلَامِ قَائِمًا وَاحْفَظْنِي بِالْإِسْلَامِ قَاعِدًا وَاحْ"
    "فَظْنِي بِالْإِسْلَامِ رَاقِدًا وَلَا تُشْمِتْ بِي عَدُوًّا وَلَا حَاسِدًا ❁ اللَّهُمَّ إِنِّي"
    " أَسْأَلُكَ مِنْ كُلِّ خَيْرٍ خَزَائِنُهُ بِيَدِكَ وَأَعُوذُ بِكَ مِنْ شَرِّ مَا أَنْتَ آخِذٌ "
    "بِنَاصِيَتِهِ ❁ اللَّهُمَّ إِنِّي أَسْأَلُكَ عِيشَةً نَقِيَّةً وَمِيتَةً سَوِيَّةً وَمَرَدًّا "
    "غَيْرَ مَخْزِيٍّ وَلَا فَاضِحٍ ❁ اللَّهُمَّ إِنِّي ضَعِيفٌ فَقَوِّنِي فِي رِضَاكَ ضَعْفِي وَخُ"
    "ذْ إِلَى الْخَيْرِ بِنَاصِيَتِي وَاجْعَلِ الْإِسْلَامَ مُنْتَهَى رِضَايَ اللَّهُمَّ إِنِّي ضَع"
    "ِيفٌ فَقَوِّنِي وَإِنِّي ذَلِيلٌ فَأَعِزَّنِي وَإِنِّي فَقِيرٌ فَارْزُقْنِي ❁ اللَّهُمَّ إِنِّ"
    "ي أَسْأَلُكَ خَيْرَ الْمَسْأَلَةِ وَخَيْرَ الدُّعَاءِ وَخَيْرَ النَّجَاحِ وَخَيْرَ الْعَمَلِ و"
    "َخَيْرَ الثَّوَابِ وَخَيْرَ الْحَيَاةِ وَخَيْرَ الْمَمَاتِ وَثَبِّتْنِي وَثَقِّلْ مَوَازِينِي "
    "وَحَقِّقْ إِيمَانِي وَارْفَعْ دَرَجَتِي وَتَقَبَّلْ صَلَوَاتِي وَاغْفِرْ خَطِيئَتِي وَأَسْأَلُ"
    "كَ الدَّرَجَاتِ الْعُلَا مِنَ الْجَنَّةِ آمِينَ ❁ اللَّهُمَّ إِنِّي أَسْأَلُكَ فَوَاتِحَ الْخَ"
    "يْرِ وَخَوَاتِمَهُ وَجَوَامِعَهُ وَأَوَّلَهُ وَآخِرَهُ وَظَاهِرَهُ وَبَاطِنَهُ وَالدَّرَجَاتِ "
    "الْعُلَا مِنَ الْجَنَّةِ آمِينَ ❁ اللَّهُمَّ وَنَجِّنِي مِنَ النَّارِ وَارْزُقْنِي مَغْفِرَةً "
    "بِاللَّيْلِ وَالنَّهَارِ وَالْمَنْزِلَ الصَّالِحَ مِنَ الْجَنَّةِ آمِينَ ❁ اللَّهُمَّ إِنِّي أ"
    "َسْأَلُكَ خَلَاصًا مِنَ النَّارِ سَالِمًا وَأَنْ تُدْخِلَنِي الْجَنَّةَ آمِنًا ❁ اللَّهُمَّ إِ"
    "نِّي أَسْأَلُكَ خَيْرَ مَا آتَى وَخَيْرَ مَا أَفْعَلُ وَخَيْرَ مَا أَعْمَلُ وَخَيْرَ مَا بَطَن"
    "َ وَخَيْرَ مَا ظَهَرَ وَالدَّرَجَاتِ الْعُلَا مِنَ الْجَنَّةِ آمِينَ ❁ اللَّهُمَّ إِنِّي أَسْأ"
    "َلُكَ أَنْ تَرْفَعَ ذِكْرِي وَتَضَعَ وِزْرِي وَتُصْلِحَ أَمْرِي وَتُطَهِّرَ قَلْبِي وَتُحَسِّن"
    "َ فَرْجِي وَتُنَوِّرَ لِي فِي قَبْرِي وَتَغْفِرَ لِي ذَنْبِي وَأَسْأَلُكَ الدَّرَجَاتِ الْعُلَ"
    "ا مِنَ الْجَنَّةِ آمِينَ ❁ اللَّهُمَّ إِنِّي أَسْأَلُكَ أَنْ تُبَارِكَ فِي سَمْعِي وَفِي بَصَر"
    "ِي وَفِي رُوحِي وَفِي خَلْقِي وَفِي خُلُقِي وَفِي أَهْلِي وَفِي مَالِي وَفِي حَيَاتِي وَفِي مَ"
    "حْيَايَ وَفِي مَمَاتِي وَفِي أَعْمَالِي اللَّهُمَّ وَتَقَبَّلْ حَسَنَاتِي وَأَسْأَلُكَ الدَّرَ"
    "جَاتِ الْعُلَا مِنَ الْجَنَّةِ آمِينَ ❁ اللَّهُمَّ اجْعَلْ أَوْسَعَ رِزْقِكَ عَلَيَّ عِنْدَ كِ"
    "بَرِ سِنِّي وَانْقِطَاعِ عُمْرِي يَا مَنْ لَا تَرَاهُ الْأَعْيُنُ فِي الدُّنْيَا وَلَا تُخَالِ"
    "طُهُ الظُّنُونُ وَلَا يَصِفُهُ الْوَاصِفُونَ وَلَا تُغَيِّرُهُ الْحَوَادِثُ وَلَا يَخْشَى الدَ"
    "ّوَائِرَ يَعْلَمُ مَثَاقِيلَ الْجِبَالِ وَمَكَايِيلَ الْبِحَارِ وَعَدَدَ قَطْرِ الْأَمْطَارِ و"
    "َعَدَدَ وَرَقِ الْأَشْجَارِ وَعَدَدَ مَا أَظْلَمَ عَلَيْهِ اللَّيْلُ وَأَشْرَقَ عَلَيْهِ النَّ"
    "هَارُ وَلَا تَوَارَى مِنْهُ سَمَاءٌ سَمَاءً وَلَا أَرْضٌ أَرْضًا وَلَا بَحْرٌ مَا فِي قَعْرِهِ"
    " وَلَا جَبَلٌ مَا فِي وَعْرِهِ اجْعَلْ خَيْرَ عُمْرِي آخِرَهُ وَخَيْرَ أَعْمَالِي خَوَاتِمَهُ "
    "وَخَيْرَ أَيَّامِي يَوْمَ أَلْقَاكَ فِيهِ يَا وَلِيَّ الْإِسْلَامِ وَأَهْلِهِ ثَبِّتْنِي بِهِ "
    "حَتَّى أَلْقَاكَ ❁ اللَّهُمَّ إِنِّي أَسْأَلُكَ غِنَايَ وَغِنَى مَوْلَايَ اللَّهُمَّ اغْفِرْ ل"
    "ِي وَارْحَمْنِي وَأَدْخِلْنِي الْجَنَّةَ ❁ اللَّهُمَّ اجْعَلْنِي صَابِرًا وَاجْعَلْنِي شَاكِرً"
    "ا وَاجْعَلْنِي فِي أَعْيُنِي صَغِيرًا وَفِي أَعْيُنِ النَّاسِ كَبِيرًا ❁ اللَّهُمَّ إِنِّي أَس"
    "ْأَلُكَ عِلْمًا نَافِعًا وَعَمَلًا مُتَقَبَّلًا وَرِزْقًا حَلَالًا طَيِّبًا ❁ اللَّهُمَّ إِنِّ"
    "ي أَسْتَغْفِرُكَ لِذَنْبِي وَأَسْتَهْدِيكَ لِمَرَاشِدِ أَمْرِي وَأَسْتَجِيرُكَ مِنْ شَرِّ نَفْ"
    "سِي وَأَتُوبُ إِلَيْكَ فَتُبْ عَلَيَّ إِنَّكَ أَنْتَ رَبِّي اللَّهُمَّ فَاجْعَلْ رَغْبَتِي إِل"
    "َيْكَ وَاجْعَلْ غِنَايَ فِي صَدْرِي وَبَارِكْ لِي فِيمَا رَزَقْتَنِي وَتَقَبَّلْ مِنِّي إِنَّك"
    "َ أَنْتَ رَبِّي يَا مَنْ أَظْهَرَ الْجَمِيلَ وَسَتَرَ الْقَبِيحَ يَا مَنْ لَا يُؤَاخِذُ بِالْج"
    "َرِيرَةِ وَلَا يَهْتِكُ السِّتْرَ يَا أَعْظَمَ الْعَفْوِ يَا حَسَنَ التَّجَاوُزِ يَا وَاسِعَ ا"
    "لْمَغْفِرَةِ يَا بَاسِطَ الْيَدَيْنِ بِالرَّحْمَةِ يَا صَاحِبَ كُلِّ نَجْوَى يَا مُنْتَهَى كُل"
    "ِّ شَكْوَى يَا كَرِيمَ الصَّفْحِ يَا أَعْظَمَ الْمَنِّ يَا مُبْتَدِئَ النِّعَمِ قَبْلَ اسْتِحْ"
    "قَاقِهَا يَا رَبَّنَا وَيَا سَيِّدَنَا وَيَا مَوْلَانَا وَيَا غَايَةَ رَغْبَتِنَا أَسْأَلُكَ ي"
    "َا اللَّهُ أَنْ لَا تُشْوِيَ خَلْقِي بِالنَّارِ ❁ اللَّهُمَّ إِنِّي أَسْأَلُكَ مِنْ فَضْلِكَ و"
    "َرَحْمَتِكَ فَإِنَّهُ لَا يَمْلِكُهَا إِلَّا أَنْتَ اللَّهُمَّ أَحْسَنْتَ خَلْقِي فَأَحْسِنْ خ"
    "ُلُقِي رَبِّ اغْفِرْ وَارْحَمْ وَاهْدِنِي السَّبِيلَ الْأَقْوَمَ ❁ اللَّهُمَّ رَبَّ النَّبِيِّ"
    " مُحَمَّدٍ صَلَّى اللَّهُ تَعَالَى عَلَيْهِ وَسَلَّمَ اغْفِرْ لِي ذَنْبِي وَاذْهِبْ غَيْظَ قَل"
    "ْبِي وَأَجِرْنِي مِنْ مُضِلَّاتِ الْفِتَنِ مَا أَحْيَيْتَنَا اللَّهُمَّ ارْزُقْنِي طَيِّبًا وَ"
    "اسْتَعْمِلْنِي طَيِّبًا ❁ اللَّهُمَّ أَسْأَلُكَ مِنْ فُجَاءَةِ الْخَيْرِ وَأَعُوذُ بِكَ مِنْ ف"
    "ُجَاءَةِ الشَّرِّ ❁ اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ وَإِلَيْكَ يَعُودُ السَّل"
    "َامُ أَسْأَلُكَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ أَنْ تَسْتَجِيبَ لَنَا دَعْوَتَنَا وَأَنْ تُ"
    "عْطِيَنَا رَغْبَتَنَا وَأَنْ تُغْنِيَنَا عَمَّنْ أَغْنَيْتَهُ عَنَّا مِنْ خَلْقِكَ رَبِّ قِنِي"
    " عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ ❁ اللَّهُمَّ خِرْ لِي وَاخْتَرْ لِي ❁ وَفِي الصَّحِيحِ كَ"
    "انَ أَكْثَرَ دُعَاءِ النَّبِيِّ صَلَّى اللَّهُ تَعَالَى عَلَيْهِ وَسَلَّمَ اللَّهُمَّ رَبَّنَا"
    " آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ ❁ بِسْمِ ال"
    "لَّهِ عَلَى نَفْسِي وَمَالِي وَدِينِي ❁ اللَّهُمَّ رَضِّنِي بِقَضَائِكَ وَبَارِكْ لِي فِيمَا ق"
    "ُدِّرَ لِي حَتَّى لَا أُحِبَّ تَعْجِيلَ مَا أَخَّرْتَ وَلَا تَأْخِيرَ مَا عَجَّلْتَ ❁ اللَّهُم"
    "َّ لَا عَيْشَ إِلَّا عَيْشَ الْآخِرَةِ ❁ اللَّهُمَّ أَحْيِنِي مِسْكِينًا وَأَمِتْنِي مِسْكِينً"
    "ا وَاحْشُرْنِي فِي زُمْرَةِ الْمَسَاكِينَ ❁ اللَّهُمَّ اجْعَلْنِي مِنَ الَّذِينَ إِذَا أَحْسَن"
    "ُوا اسْتَبْشَرُوا وَإِذَا أَسَاءُوا اسْتَغْفَرُوا ❁ اللَّهُمَّ إِنِّي أَسْأَلُكَ رَحْمَةً مِنْ"
    " عِنْدِكَ تَهْدِي بِهَا قَلْبِي وَتَجْمَعُ بِهَا أَمْرِي وَتَلُمُّ بِهَا شَعْثِي وَتُصْلِحُ بِ"
    "هَا غَائِبِي وَتَرْفَعُ بِهَا شَاهِدِي وَتُزَكِّي بِهَا أَعْمَالِي وَتُلْهِمُنِي بِهَا رُشْدِي"
    " وَتَرُدُّ بِهَا أُلْفَتِي وَتَعْصِمُنِي بِهَا مِنْ كُلِّ سُوءٍ ❁ اللَّهُمَّ آتِنِي إِيمَانًا "
    "لَا يَرْتَدُّ وَيَقِينًا لَيْسَ بَعْدَهُ كُفْرٌ وَرَحْمَةً أَنَالُ بِهَا شَرَفَ كَرَامَتِكَ فِ"
    "ي الدُّنْيَا وَالْآخِرَةِ ❁ اللَّهُمَّ إِنِّي أَسْأَلُكَ الْفَوْزَ فِي الْقَضَاءِ وَنُزُولَ ال"
    "شُّهَدَاءِ وَعَيْشَ السُّعَدَاءِ وَمُرَافَقَةَ الْأَنْبِيَاءِ وَالنَّصْرَ عَلَى الْأَعْدَاءِ إ"
    "ِنَّكَ سَمِيعُ الدُّعَاءِ ❁ اللَّهُمَّ إِنِّي أُنْزِلُ بِكَ حَاجَتِي وَإِنْ قَصُرَ رَأْيِي وَض"
    "َعُفَ عَمَلِي افْتَقَرْتُ إِلَى رَحْمَتِكَ فَأَسْأَلُكَ يَا قَاضِيَ الْأُمُورِ وَيَا شَافِيَ ا"
    "لصُّدُورِ كَمَا تُجِيرُ بَيْنَ الْبُحُورِ أَنْ تُجِيرَنِي مِنْ عَذَابِ السَّعِيرِ وَمِنْ دَعْو"
    "َةِ الثُّبُورِ وَمِنْ فِتْنَةِ الْقُبُورِ ❁ اللَّهُمَّ مَا قَصُرَ عَنْهُ رَأْيِي وَضَعُفَ عَنْ"
    "هُ عَمَلِي وَلَمْ تَبْلُغْهُ نِيَّتِي وَمَسْأَلَتِي مِنْ خَيْرٍ وَعَدْتَهُ أَحَدًا مِنْ خَلْقِ"
    "كَ أَوْ خَيْرٍ أَنْتَ مُعْطِيهِ أَحَدًا مِنْ عِبَادِكَ فَإِنِّي أَرْغَبُ إِلَيْكَ فِيهِ وَأَسْ"
    "أَلُكَهُ بِرَحْمَتِكَ رَبَّ الْعَالَمِينَ ❁ اللَّهُمَّ ذَا الْحَبْلِ الشَّدِيدِ وَالْأَمْرِ ال"
    "رَّشِيدِ أَسْأَلُكَ الْأَمْنَ يَوْمَ الْوَعْدِ وَالْجَنَّةَ يَوْمَ الْخُلُودِ مَعَ الْمُقَرَّب"
    "ِينَ الشُّهُودِ الرُّكَّعِ السُّجُودِ الْمُوفِينَ بِالْعُهُودِ إِنَّكَ رَحِيمٌ وَدُودٌ إِنَّكَ"
    " تَفْعَلُ مَا تُرِيدُ ❁ اللَّهُمَّ اجْعَلْنِي هَادِيًا مُهْتَدِيًا غَيْرَ ضَالٍّ وَلَا مُضِلٍّ"
    " سِلْمًا لِأَوْلِيَائِكَ وَحَرْبًا لِأَعْدَائِكَ نُحِبُّ بِحُبِّكَ مَنْ أَحَبَّكَ وَنُعَادِي ب"
    "ِعَدَاوَتِكَ مَنْ خَالَفَكَ ❁ اللَّهُمَّ هَذَا الدُّعَاءُ وَعَلَيْكَ الْإِجَابَةُ وَهَذَا الْج"
    "َهْدُ وَعَلَيْكَ التُّكْلَانُ ❁ اللَّهُمَّ اجْعَلْ لِي نُورًا فِي قَلْبِي وَنُورًا فِي قَبْرِي"
    " وَنُورًا بَيْنَ يَدَيَّ وَنُورًا مِنْ خَلْفِي وَنُورًا عَنْ يَمِينِي وَنُورًا عَنْ شِمَالِي و"
    "َنُورًا مِنْ فَوْقِي وَنُورًا مِنْ تَحْتِي وَنُورًا فِي سَمْعِي وَنُورًا فِي بَصَرِي وَنُورًا "
    "فِي شَعْرِي وَنُورًا فِي بَشَرِي وَنُورًا فِي لَحْمِي وَنُورًا فِي دَمِي وَنُورًا فِي عِظَامِي"
    " اللَّهُمَّ أَعْظِمْ لِي نُورًا وَآتِنِي نُورًا وَاجْعَلْ لِي نُورًا وَزِدْنِي نُورًا وَزِدْنِ"
    "ي نُورًا وَزِدْنِي نُورًا ❁ سُبْحَانَ الَّذِي تَعَطَّفَ بِالْعِزِّ وَقَالَ بِهِ سُبْحَانَ الَّ"
    "ذِي لَبِسَ الْمَجْدَ وَتَكَرَّمَ بِهِ سُبْحَانَ الَّذِي لَا يَنْبَغِي التَّسْبِيحُ إِلَّا لَهُ"
    " سُبْحَانَ مَنْ أَحْصَى كُلَّ شَيْءٍ بِعِلْمِهِ سُبْحَانَ ذِي الْفَضْلِ وَالطَّوْلِ سُبْحَانَ "
    "ذِي الْفَضْلِ وَالنِّعَمِ سُبْحَانَ ذِي الْمَجْدِ وَالْكَرَمِ سُبْحَانَ ذِي الْجَلَالِ وَالْإِ"
    "كْرَامِ ❁ اللَّهُمَّ لَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ وَلَا تَنْزِعْ مِنِّي صَالِحً"
    "ا مَا آتَيْتَنِي ❁ اللَّهُمَّ إِنَّكَ لَسْتَ بِإِلَهٍ اسْتَحْدَثْنَاهُ وَلَا بِرَبٍّ يَبِيدُ ذ"
    "ِكْرُهُ ابْتَدَأْنَاهُ وَلَا عَلَيْكَ شُرَكَاءُ يَقْضُونَ مَعَكَ وَلَا كَانَ لَنَا قَبْلَكَ مِ"
    "نْ إِلَهٍ نَلْجَأُ إِلَيْهِ وَنَذَرُكَ وَلَا أَعَانَكَ عَلَى خَلْقِنَا أَحَدٌ فَنُشْرِكَهُ فِي"
    "كَ تَبَارَكْتَ وَتَعَالَيْتَ فَنَسْأَلُكَ لَا إِلَهَ إِلَّا أَنْتَ اغْفِرْ لِي ❁ اللَّهُمَّ إِ"
    "نَّكَ تَسْمَعُ كَلَامِي وَتَرَى مَكَانِي وَتَعْلَمُ سِرِّي وَعَلَانِيَّتِي وَلَا يَخْفَى عَلَي"
    "ْكَ شَيْءٌ مِنْ أَمْرِي وَأَنَا الْبَائِسُ الْفَقِيرُ الْمُسْتَغِيثُ الْمُسْتَجِيرُ الْوَجِلُ "
    "الْمُشْفِقُ الْمُقِرُّ الْمُعْتَرِفُ بِذَنْبِهِ أَسْأَلُكَ مَسْأَلَةَ الْمِسْكِينِ وَأَبْتَهِل"
    "ُ إِلَيْكَ ابْتِهَالَ الْمُذْنِبِ الذَّلِيلِ وَأَدْعُوكَ دُعَاءَ الْخَائِفِ الضَّرِيرِ وَدُعَا"
    "ءَ مَنْ خَضَعَتْ لَكَ رَقَبَتُهُ وَفَاضَتْ لَكَ عَبْرَتُهُ وَذَلَّ لَكَ جِسْمُهُ وَرَغَمَ لَكَ"
    " أَنْفُهُ ❁ اللَّهُمَّ لَا تَجْعَلْنِي بِدُعَائِكَ شَقِيًّا وَكُنْ بِي رَؤُوفًا رَحِيمًا يَا خ"
    "َيْرَ الْمَسْئُولِينَ وَيَا خَيْرَ الْمُعْطِينَ ❁ اللَّهُمَّ إِلَيْكَ أَشْكُو ضَعْفَ قُوَّتِي "
    "وَقِلَّةَ حِيلَتِي وَهَوَانِي عَلَى النَّاسِ يَا أَرْحَمَ الرَّاحِمِينَ إِلَى مَنْ تَكِلُنِي إ"
    "ِلَى عَدُوٍّ يَتَجَهَّمُنِي أَمْ إِلَى قَرِيبٍ مَلَّكْتَهُ أَمْرِي إِنْ لَمْ تَكُنْ سَاخِطًا ع"
    "َلَيَّ فَلَا أُبَالِي غَيْرَ أَنَّ عَافِيَتَكَ أَوْسَعُ لِي أَعُوذُ بِنُورِ وَجْهِكَ الْكَرِيم"
    "ِ الَّذِي أَضَاءَتْ لَهُ السَّمَاوَاتُ وَأَشْرَقَتْ لَهُ الظُّلُمَاتُ وَصَلَحَ عَلَيْهِ أَمْرُ"
    " الدُّنْيَا وَالْآخِرَةِ أَنْ تُحِلَّ عَلَيَّ غَضَبَكَ أَوْ تُنْزِلَ عَلَيَّ سَخَطَكَ وَلَكَ ا"
    "لْعُتْبَى حَتَّى تَرْضَى وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِكَ ❁ اللَّهُمَّ وَقِيَّةً كَوَقِي"
    "َّةِ الْوَالِدِ ❁ اللَّهُمَّ إِنَّا نَسْأَلُكَ قُلُوبًا أَوَّاهَةً مُخْبِتَةً مُنِيبَةً فِي سَ"
    "بِيلِكَ ❁ اللَّهُمَّ إِنِّي أَسْأَلُكَ إِيمَانًا يُبَاشِرُ قَلْبِي وَيَقِينًا صَادِقًا حَتَّى "
    "أَعْلَمَ أَنَّهُ لَا يُصِيبُنِي إِلَّا مَا كَتَبْتَ لِي وَرِضًا مِنَ الْمَعِيشَةِ بِمَا قَسَمْ"
    "تَ لِي ❁ اللَّهُمَّ لَكَ الْحَمْدُ كَالَّذِي نَقُولُ وَخَيْرًا مِمَّا نَقُولُ اللَّهُمَّ لَكَ "
    "صَلَوَاتِي وَنُسُكِي وَمَحْيَايَ وَمَمَاتِي وَإِلَيْكَ مَآبِي وَلَكَ رَبِّ تُرَاثِي ❁ اللَّهُم"
    "َّ إِنِّي أَعُوذُ بِكَ مِنْ عَذَابِ الْقَبْرِ وَوَسْوَسَةِ الصَّدْرِ وَشَتَاتِ الْأَمْرِ ❁ الل"
    "َّهُمَّ إِنِّي أَسْأَلُكَ مِنْ خَيْرِ مَا تَجِيءُ بِهِ الرِّيَاحُ وَأَعُوذُ بِكَ مِنْ شَرِّ مَ"
    "ا تَجِيءُ بِهِ الرِّيَاحُ ❁ اللَّهُمَّ اجْعَلْنِي أُعَظِّمُ شُكْرَكَ وَأُكْثِرُ ذِكْرَكَ وَأَت"
    "َّبِعُ نَصِيحَتَكَ وَأَحْفَظُ وَصِيَّتَكَ ❁ اللَّهُمَّ إِنَّ قُلُوبَنَا وَنَوَاصِيَنَا وَجَوَا"
    "رِحَنَا بِيَدِكَ لَمْ تُمَلِّكْنَا مِنْهَا شَيْئًا فَإِذَا فَعَلْتَ ذَلِكَ بِنَا فَكُنْ أَنْتَ"
    " وَلِيَّنَا وَاهْدِنَا إِلَى سَوَاءِ السَّبِيلِ ❁ اللَّهُمَّ اجْعَلْ حُبَّكَ أَحَبَّ الْأَشْيَ"
    "اءِ إِلَيَّ وَاجْعَلْ خَشْيَتَكَ أَخْوَفَ الْأَشْيَاءِ عِنْدِي وَاقْطَعْ عَنِّي حَاجَةَ الدُّن"
    "ْيَا بِالشَّوْقِ إِلَى لِقَائِكَ وَإِذَا أَقَرَّتْ أَعْيُنُ أَهْلِ الدُّنْيَا مِنْ دُنْيَاهُمْ"
    " فَأَقْرِرْ عَيْنِي مِنْ عِبَادَتِكَ ❁ اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ شَرِّ الْأَعْمَىيْن"
    "ِ السَّيْلِ وَالْبَعِيرِ السَّوْءِ ❁ اللَّهُمَّ إِنِّي أَسْأَلُكَ الصِّحَّةَ وَالْعِفَّةَ وَال"
    "ْأَمَانَةَ وَحُسْنَ الْخُلُقِ وَالرِّضَا بِالْقَدَرِ ❁ اللَّهُمَّ لَكَ الْحَمْدُ شُكْرًا وَلَك"
    "َ الْمَنُّ فَضْلًا ❁ اللَّهُمَّ إِنِّي أَسْأَلُكَ التَّوْفِيقَ لِمَحَبَّتِكَ مِنَ الْأَعْمَالِ"
    " وَصِدْقَ التَّوَكُّلِ عَلَيْكَ وَحُسْنَ الظَّنِّ بِكَ ❁ اللَّهُمَّ افْتَحْ مَسَامِعَ قَلْبِي "
    "لِذِكْرِكَ وَارْزُقْنِي طَاعَتَكَ وَطَاعَةَ رَسُولِكَ وَعَمَلًا بِكِتَابِكَ ❁ اللَّهُمَّ اجْعَ"
    "لْنِي أَخْشَاكَ كَأَنِّي أَرَاكَ أَبَدًا حَتَّى أَلْقَاكَ وَأَسْعِدْنِي بِتَقْوَاكَ وَلَا تُشْ"
    "قِنِي بِمَعْصِيَتِكَ وَاخْتِرْ لِي فِي قَضَائِكَ وَبَارِكْ لِي فِي قَدَرِكَ حَتَّى لَا أُحِبَّ"
    " تَعْجِيلَ مَا أَخَّرْتَ وَلَا تَأْخِيرَ مَا عَجَّلْتَ وَاجْعَلْ غِنَايَ فِي نَفْسِي ❁ اللَّهُ"
    "مَّ لُطْفًا بِي فِي تَيْسِيرِ كُلِّ عَسِيرٍ فَإِنَّ تَيْسِيرَ كُلِّ عَسِيرٍ عَلَيْكَ يَسِيرٌ و"
    "َأَسْأَلُكَ الْيُسْرَ وَالْمُعَافَاةَ فِي الدُّنْيَا وَالْآخِرَةِ ❁ اللَّهُمَّ اعْفُ عَنِّي فَ"
    "إِنَّكَ عَفُوٌّ كَرِيمٌ ❁ اللَّهُمَّ طَهِّرْ قَلْبِي مِنَ النِّفَاقِ وَأَعْمَالِي مِنَ الرِّيَ"
    "اءِ وَلِسَانِي مِنَ الْكَذِبِ وَعَيْنِي مِنَ الْخِيَانَةِ فَإِنَّكَ تَعْلَمُ خَائِنَةَ الْأَعْ"
    "يُنِ وَمَا تُخْفِي الصُّدُورُ ❁ اللَّهُمَّ ارْزُقْنِي عَيْنَيْنِ هَطَّالَتَيْنِ تَسْقِيَانِ ال"
    "ْقَلْبَ بِذُرُوفِ الدَّمْعِ مِنْ خَشْيَتِكَ قَبْلَ أَنْ تَكُونَ الدُّمُوعُ دَمًا وَالْأَضْرَاس"
    "ُ جَمْرًا ❁ اللَّهُمَّ أَعْفِنِي فِي قُدْرَتِكَ وَأَدْخِلْنِي فِي رَحْمَتِكَ وَاقْضِ أَجَلِي ف"
    "ِي طَاعَتِكَ وَاخْتِمْ لِي بِخَيْرِ أَعْمَالِي وَاجْعَلْ ثَوَابَهُ الْجَنَّةَ</p>";

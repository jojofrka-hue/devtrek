import 'package:flutter/material.dart';

import 'machine_lesson.dart';

// The data half: where a program's values live, how they are encoded, and
// how they reach the outside world.
const List<MachineLesson> dataPathLessons = [
  MachineLesson(
    id: 'memory_hierarchy',
    titleEn: 'The memory hierarchy',
    titleAr: 'هرمية الذاكرة',
    summaryEn:
        'Registers, cache, RAM, storage: faster means smaller and dearer.',
    summaryAr: 'مسجلات ومخبأ وRAM وتخزين: الأسرع أصغر وأغلى.',
    icon: Icons.layers_rounded,
    sections: [
      MachineSection(
        headingEn: 'Why layers?',
        headingAr: 'لماذا طبقات؟',
        bodyEn:
            'Fast memory is expensive per byte, so machines keep a little very '
            'fast memory close to the CPU and a lot of slow memory farther away. '
            'Locality — recently used things get used again — makes the trick '
            'work: most accesses hit the fast layers.',
        bodyAr:
            'الذاكرة السريعة غالية لكل بايت، لذا تحتفظ الآلات بقليل من الذاكرة '
            'فائقة السرعة قرب المعالج وكثير من الذاكرة البطيئة أبعد منه. '
            'والمحلية — ما استُخدم حديثاً يُستخدم مجدداً — تجعل الحيلة تنجح: '
            'معظم الوصولات تصيب الطبقات السريعة.',
      ),
      MachineSection(
        headingEn: 'The layers, top to bottom',
        headingAr: 'الطبقات من الأعلى للأسفل',
        bodyEn:
            'Registers (bytes, under 1 ns), L1/L2/L3 cache (KB to MB, a few ns), '
            'RAM (GB, around 100 ns, volatile), then SSD/HDD (TB, microseconds to '
            'milliseconds, persistent). Volatile means content disappears when '
            'power is off.',
        bodyAr:
            'مسجلات (بايتات، أقل من 1 نانوثانية)، مخبأ L1/L2/L3 (كيلوبايتات إلى '
            'ميغابايتات، نانوثوانٍ قليلة)، RAM (غيغابايتات، نحو 100 نانوثانية، '
            'متطايرة)، ثم SSD/HDD (تيرابايتات، ميكروثوانٍ إلى مليثوانٍ، دائمة). '
            'ومتطايرة تعني أن المحتوى يختفي عند انقطاع الطاقة.',
      ),
      MachineSection(
        headingEn: 'Feel it in code',
        headingAr: 'اشعر به في الكود',
        bodyEn:
            'Sequential access rides cache lines; jumping with a stride misses '
            'more. Same operation count, different real speed — this is why '
            'loop order matters in C and Python alike.',
        bodyAr:
            'الوصول المتسلسل يركب أسطر المخبأ؛ والقفز بخطوة ثابتة يخطئ أكثر. '
            'عدد العمليات نفسه لكن السرعة الفعلية مختلفة — لهذا يهم ترتيب '
            'الحلقات في C وPython معاً.',
        code:
            'int a[1000000];\n'
            'for (int i = 0; i < 1000000; i++) a[i] = i;       // sequential\n'
            'for (int i = 0; i < 1000000; i += 64) a[i] *= 2;  // strided',
      ),
    ],
    terms: [
      MachineTerm(
        termEn: 'Cache',
        termAr: 'الذاكرة المخبئية',
        defEn: 'Small fast memory keeping recently used data near the CPU.',
        defAr: 'ذاكرة صغيرة سريعة تبقي البيانات المستخدمة حديثاً قرب المعالج.',
      ),
      MachineTerm(
        termEn: 'RAM',
        termAr: 'ذاكرة الوصول العشوائي',
        defEn: 'Main working memory; volatile and byte-addressable.',
        defAr: 'ذاكرة العمل الرئيسية؛ متطايرة ومعنونة بالبايت.',
      ),
      MachineTerm(
        termEn: 'Volatile',
        termAr: 'متطايرة',
        defEn: 'Loses content when power is removed.',
        defAr: 'تفقد محتواها عند زوال الطاقة.',
      ),
      MachineTerm(
        termEn: 'Locality',
        termAr: 'المحلية',
        defEn: 'The tendency to reuse nearby or recent data.',
        defAr: 'ميل البرنامج لإعادة استخدام بيانات قريبة أو حديثة.',
      ),
    ],
    quiz: [
      MachineQuiz(
        questionEn: 'Which is fastest?',
        questionAr: 'أيها الأسرع؟',
        optionsEn: ['Registers', 'RAM', 'SSD'],
        optionsAr: ['المسجلات', 'RAM', 'SSD'],
        correctIndex: 0,
        explanationEn: 'Registers sit inside the core: about one cycle.',
        explanationAr: 'المسجلات داخل النواة نفسها: نحو دورة واحدة.',
      ),
      MachineQuiz(
        questionEn: 'Which loses its data when power is off?',
        questionAr: 'أيها يفقد بياناته عند انقطاع الطاقة؟',
        optionsEn: ['RAM', 'SSD', 'HDD'],
        optionsAr: ['RAM', 'SSD', 'HDD'],
        correctIndex: 0,
        explanationEn: 'RAM is volatile; disks keep data without power.',
        explanationAr: 'RAM متطايرة؛ والأقراص تحتفظ بالبيانات بلا طاقة.',
      ),
    ],
  ),
  MachineLesson(
    id: 'data_representation',
    titleEn: 'Bits, bytes & numbers',
    titleAr: 'بتات وبايتات وأرقام',
    summaryEn: 'Everything is binary: integers, text, images and your code.',
    summaryAr: 'كل شيء ثنائي: الأعداد والنصوص والصور وشيفرتك.',
    icon: Icons.tag_rounded,
    sections: [
      MachineSection(
        headingEn: 'Bits and bytes',
        headingAr: 'بتات وبايتات',
        bodyEn:
            'A bit is one 0/1 switch; 8 bits make a byte. n bits can represent '
            '2^n values. The number 13 is 1101 in binary because 8 + 4 + 1 = 13. '
            'Every value your program touches is ultimately such a pattern.',
        bodyAr:
            'البت مفتاح واحد 0/1؛ و8 بتات تصنع بايتاً. n بتاً تمثل 2^n قيمة. '
            'والعدد 13 هو 1101 ثنائياً لأن 8 + 4 + 1 = 13. كل قيمة يلمسها '
            'برنامجك هي في النهاية مثل هذا النمط.',
      ),
      MachineSection(
        headingEn: "Negative numbers: two's complement",
        headingAr: 'الأعداد السالبة: متمم الاثنين',
        bodyEn:
            'To negate: flip all bits and add one. In 4 bits, -3 is 1101. The '
            'beauty: the same addition circuit works for signed and unsigned '
            'numbers, which is why virtually all CPUs use this encoding.',
        bodyAr:
            'للنفي: اقلب كل البتات وأضف واحداً. في 4 بتات، -3 هو 1101. '
            'والجمال: دائرة الجمع نفسها تعمل للأعداد الموقعة وغير الموقعة، '
            'ولهذا تستخدم كل المعالجات تقريباً هذا الترميز.',
      ),
      MachineSection(
        headingEn: 'Text is numbers too',
        headingAr: 'النص أرقام أيضاً',
        bodyEn:
            "ASCII maps 'A' to 65; Unicode maps Arabic letters to larger numbers; "
            'UTF-8 encodes them into 1 to 4 bytes. Your source file is just bytes '
            'until a compiler or interpreter reads it.',
        bodyAr:
            'ASCII يعيّن \'A\' إلى 65؛ ويونيكود يعيّن الحروف العربية إلى أرقام '
            'أكبر؛ وUTF-8 يرمزها في 1 إلى 4 بايتات. ملف شيفرتك مجرد بايتات '
            'حتى يقرأه مترجم أو مفسر.',
        code:
            'printf("%d\\n", \'A\');    // 65\n'
            'printf("%d\\n", 0b1101);  // 13',
      ),
    ],
    terms: [
      MachineTerm(
        termEn: 'Bit',
        termAr: 'بت',
        defEn: 'One binary digit: 0 or 1.',
        defAr: 'رقم ثنائي واحد: 0 أو 1.',
      ),
      MachineTerm(
        termEn: 'Byte',
        termAr: 'بايت',
        defEn: '8 bits; the usual addressable memory unit.',
        defAr: '8 بتات؛ وحدة الذاكرة المعتادة للعنونة.',
      ),
      MachineTerm(
        termEn: "Two's complement",
        termAr: 'متمم الاثنين',
        defEn: 'Signed encoding: flip bits and add one to negate.',
        defAr: 'ترميز موقع: اقلب البتات وأضف واحداً للنفي.',
      ),
      MachineTerm(
        termEn: 'Encoding',
        termAr: 'ترميز',
        defEn: 'Agreed mapping from symbols to byte patterns.',
        defAr: 'اتفاق يعيّن الرموز إلى أنماط بايتات.',
      ),
    ],
    quiz: [
      MachineQuiz(
        questionEn: '13 in binary is...',
        questionAr: '13 ثنائياً هو...',
        optionsEn: ['1101', '1011', '1110'],
        optionsAr: ['1101', '1011', '1110'],
        correctIndex: 0,
        explanationEn: '8 + 4 + 1 = 13, so bits 8, 4 and 1 are set.',
        explanationAr: '8 + 4 + 1 = 13، لذا بتات 8 و4 و1 مرفوعة.',
      ),
      MachineQuiz(
        questionEn: 'How many values can 8 bits hold?',
        questionAr: 'كم قيمة تحمل 8 بتات؟',
        optionsEn: ['256', '8', '128'],
        optionsAr: ['256', '8', '128'],
        correctIndex: 0,
        explanationEn: '2^8 = 256 distinct patterns.',
        explanationAr: '2^8 = 256 نمطاً مختلفاً.',
      ),
    ],
  ),
  MachineLesson(
    id: 'buses_io',
    titleEn: 'Buses & input/output',
    titleAr: 'الناقلات والإدخال والإخراج',
    summaryEn: 'Data, address and control buses; how devices talk to the CPU.',
    summaryAr: 'ناقلات البيانات والعنوان والتحكم؛ وكيف تحادث الأجهزة المعالج.',
    icon: Icons.swap_horiz_rounded,
    sections: [
      MachineSection(
        headingEn: 'Three buses, three jobs',
        headingAr: 'ثلاثة ناقلات، ثلاث مهام',
        bodyEn:
            'The address bus carries "where" (CPU to memory/devices, one way), '
            'the data bus carries "what" (both ways), and the control bus carries '
            'read/write/interrupt signals. Width matters: a 32-bit address bus '
            'addresses 2^32 bytes = 4 GB.',
        bodyAr:
            'ناقل العنوان يحمل «أين» (من المعالج إلى الذاكرة/الأجهزة، باتجاه '
            'واحد)، وناقل البيانات يحمل «ماذا» (باتجاهين)، وناقل التحكم يحمل '
            'إشارات القراءة/الكتابة/المقاطعة. والعرض يهم: ناقل عنوان 32 بت '
            'يعنون 2^32 بايت = 4 غيغابايت.',
      ),
      MachineSection(
        headingEn: 'Talking to devices',
        headingAr: 'محادثة الأجهزة',
        bodyEn:
            'Polling means the CPU keeps asking "ready?"; interrupts mean the '
            'device raises a signal and the CPU pauses its current work to serve '
            'it. Interrupts keep the CPU free for your code instead of busy '
            'waiting.',
        bodyAr:
            'الاستطلاع يعني أن المعالج يظل يسأل «جاهز؟»؛ والمقاطعة تعني أن '
            'الجهاز يرفع إشارة فيوقف المعالج عمله الحالي ليخدمها. المقاطعات '
            'تبقي المعالج متفرغاً لشيفرتك بدل انشغاله بالانتظار.',
      ),
      MachineSection(
        headingEn: 'From keyboard to variable',
        headingAr: 'من لوحة المفاتيح إلى متغير',
        bodyEn:
            'A key press becomes: keyboard controller, interrupt, OS driver, '
            'then your scanf() or input() returns. Every "simple" input crosses '
            'all these layers — worth remembering when input feels slow.',
        bodyAr:
            'ضغطة المفتاح تصبح: متحكم لوحة المفاتيح، مقاطعة، برنامج تشغيل نظام '
            'التشغيل، ثم تعود scanf() أو input() عندك. كل إدخال «بسيط» يعبر '
            'كل هذه الطبقات — تذكر ذلك حين يبدو الإدخال بطيئاً.',
      ),
    ],
    terms: [
      MachineTerm(
        termEn: 'Data bus',
        termAr: 'ناقل البيانات',
        defEn: 'Bidirectional wires carrying the actual values.',
        defAr: 'أسلاك باتجاهين تحمل القيم الفعلية.',
      ),
      MachineTerm(
        termEn: 'Address bus',
        termAr: 'ناقل العنوان',
        defEn: 'One-way wires selecting which cell or device.',
        defAr: 'أسلاك باتجاه واحد تختار الخلية أو الجهاز.',
      ),
      MachineTerm(
        termEn: 'Control bus',
        termAr: 'ناقل التحكم',
        defEn: 'Signals like read, write and interrupt request.',
        defAr: 'إشارات مثل القراءة والكتابة وطلب المقاطعة.',
      ),
      MachineTerm(
        termEn: 'Interrupt',
        termAr: 'مقاطعة',
        defEn: 'A device signal that pauses the CPU to serve it.',
        defAr: 'إشارة جهاز توقف المعالج مؤقتاً لخدمته.',
      ),
    ],
    quiz: [
      MachineQuiz(
        questionEn: 'A 32-bit address bus can address...',
        questionAr: 'ناقل عنوان 32 بت يعنون...',
        optionsEn: ['4 GB', '32 GB', '2 GB'],
        optionsAr: ['4 غيغابايت', '32 غيغابايت', '2 غيغابايت'],
        correctIndex: 0,
        explanationEn: '2^32 bytes = 4 GiB of addressable memory.',
        explanationAr: '2^32 بايت = 4 غيبيبايت من الذاكرة المعنونة.',
      ),
      MachineQuiz(
        questionEn: 'Which lets the CPU work until a device needs it?',
        questionAr: 'أيها يترك المعالج يعمل حتى يحتاجه جهاز؟',
        optionsEn: ['Interrupts', 'Polling', 'Cache'],
        optionsAr: ['المقاطعات', 'الاستطلاع', 'المخبأ'],
        correctIndex: 0,
        explanationEn: 'Interrupts notify; polling wastes cycles asking.',
        explanationAr: 'المقاطعات تُشعر؛ والاستطلاع يهدر دورات في السؤال.',
      ),
    ],
  ),
];

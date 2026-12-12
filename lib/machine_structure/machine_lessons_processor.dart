import 'package:flutter/material.dart';

import 'machine_lesson.dart';

// The processor half of the Structure Machine: what a stored-program
// computer is made of and how one instruction travels through it.
const List<MachineLesson> processorLessons = [
  MachineLesson(
    id: 'von_neumann',
    titleEn: 'Von Neumann architecture',
    titleAr: 'معمارية فون نيومان',
    summaryEn:
        'The stored-program idea: one memory holds both data and instructions.',
    summaryAr:
        'فكرة البرنامج المخزن: ذاكرة واحدة تحمل البيانات والتعليمات معاً.',
    icon: Icons.account_tree_rounded,
    sections: [
      MachineSection(
        headingEn: 'One memory for everything',
        headingAr: 'ذاكرة واحدة لكل شيء',
        bodyEn:
            'In the von Neumann model the program is not wired into the machine: '
            'instructions live in the same memory as data, as binary numbers. The '
            'CPU reads them one by one and obeys them. Changing the program means '
            'changing memory contents, not rebuilding hardware.',
        bodyAr:
            'في نموذج فون نيومان ليس البرنامج أسلاكاً داخل الآلة: التعليمات تسكن في '
            'الذاكرة نفسها التي تسكن فيها البيانات، كأرقام ثنائية. يقرأها المعالج '
            'واحدة تلو الأخرى وينفذها. تغيير البرنامج يعني تغيير محتوى الذاكرة، '
            'لا إعادة بناء العتاد.',
      ),
      MachineSection(
        headingEn: 'The four blocks',
        headingAr: 'الكتل الأربع',
        bodyEn:
            'Every von Neumann machine has: memory (stores data and instructions), '
            'the CPU (ALU + control unit + registers), input/output devices, and '
            'buses that connect them all. Sharing one bus for data and instructions '
            'creates the so-called von Neumann bottleneck.',
        bodyAr:
            'كل آلة فون نيومان تضم: الذاكرة (تخزن البيانات والتعليمات)، والمعالج '
            '(وحدة الحساب والمنطق + وحدة التحكم + المسجلات)، وأجهزة الإدخال '
            'والإخراج، والناقلات التي تربطها جميعاً. ومشاركة ناقل واحد للبيانات '
            'والتعليمات تخلق ما يسمى عنق فون نيومان.',
      ),
      MachineSection(
        headingEn: 'Why it matters to you',
        headingAr: 'لماذا يهمك هذا',
        bodyEn:
            'When your C program crashes with a bad pointer, or your Python list '
            'grows slowly, you are feeling this architecture: code and data share '
            'one address space, and memory is finite and addressed by number.',
        bodyAr:
            'حين ينهار برنامج C بسبب مؤشر خاطئ، أو تتباطأ قائمة Python وهي تكبر، '
            'فأنت تشعر بهذه المعمارية: الكود والبيانات يتشاركان فضاء عنونة واحداً، '
            'والذاكرة محدودة ومعنونة بالأرقام.',
      ),
    ],
    terms: [
      MachineTerm(
        termEn: 'Stored program',
        termAr: 'البرنامج المخزن',
        defEn:
            'Instructions kept in memory as data, loaded and changed freely.',
        defAr: 'تعليمات محفوظة في الذاكرة كبيانات، تُحمّل وتُغيّر بحرية.',
      ),
      MachineTerm(
        termEn: 'Bus',
        termAr: 'الناقل',
        defEn: 'Shared wires carrying address, data or control signals.',
        defAr: 'أسلاك مشتركة تحمل إشارات العنوان أو البيانات أو التحكم.',
      ),
      MachineTerm(
        termEn: 'Address',
        termAr: 'العنوان',
        defEn: 'The number identifying one byte (or word) in memory.',
        defAr: 'الرقم الذي يعرّف بايتاً (أو كلمة) في الذاكرة.',
      ),
      MachineTerm(
        termEn: 'Von Neumann bottleneck',
        termAr: 'عنق فون نيومان',
        defEn: 'Speed limit from sharing one path for instructions and data.',
        defAr: 'حد سرعة ناتج عن مشاركة مسار واحد للتعليمات والبيانات.',
      ),
    ],
    quiz: [
      MachineQuiz(
        questionEn: 'Where do instructions live in a von Neumann machine?',
        questionAr: 'أين تسكن التعليمات في آلة فون نيومان؟',
        optionsEn: [
          'In the same memory as data',
          'In a separate instruction-only memory',
          'Inside the power supply',
        ],
        optionsAr: [
          'في الذاكرة نفسها مع البيانات',
          'في ذاكرة منفصلة للتعليمات فقط',
          'داخل مزود الطاقة',
        ],
        correctIndex: 0,
        explanationEn: 'The stored-program idea puts code and data in one addressable memory.',
        explanationAr:
            'فكرة البرنامج المخزن تضع الكود والبيانات في ذاكرة واحدة معنونة.',
      ),
      MachineQuiz(
        questionEn: 'The von Neumann bottleneck is...',
        questionAr: 'عنق فون نيومان هو...',
        optionsEn: [
          'Sharing one bus for instructions and data',
          'A slow hard disk',
          'Too many CPU cores',
        ],
        optionsAr: [
          'مشاركة ناقل واحد للتعليمات والبيانات',
          'قرص صلب بطيء',
          'عدد أنوية معالج كبير جداً',
        ],
        correctIndex: 0,
        explanationEn:
            'One shared path means instruction fetch and data access compete.',
        explanationAr: 'المسار المشترك الواحد يجعل جلب التعليمات والوصول للبيانات يتنافسان.',
      ),
    ],
  ),
  MachineLesson(
    id: 'cpu_inside',
    titleEn: 'Inside the CPU',
    titleAr: 'داخل المعالج',
    summaryEn:
        'ALU, control unit and registers: the three teams inside every core.',
    summaryAr: 'وحدة الحساب والمنطق ووحدة التحكم والمسجلات: الفرق الثلاث داخل كل نواة.',
    icon: Icons.memory_rounded,
    sections: [
      MachineSection(
        headingEn: 'The ALU: doing the math',
        headingAr: 'وحدة الحساب والمنطق: إجراء الحساب',
        bodyEn:
            'The arithmetic-logic unit adds, subtracts, compares and performs '
            'AND/OR/shift operations. After each operation it raises flags (zero, '
            'carry, sign) that tell the control unit what happened, so conditions '
            'like if (x == 0) become flag checks.',
        bodyAr:
            'وحدة الحساب والمنطق تجمع وتطرح وتقارن وتنفذ عمليات AND/OR والإزاحة. '
            'وبعد كل عملية ترفع أعلاماً (صفر، حمل، إشارة) تخبر وحدة التحكم بما حدث، '
            'فتتحول شروط مثل if (x == 0) إلى فحوصات أعلام.',
      ),
      MachineSection(
        headingEn: 'The control unit: the conductor',
        headingAr: 'وحدة التحكم: المايسترو',
        bodyEn:
            'The control unit fetches each instruction, decodes it, and opens or '
            'closes the right paths between registers, ALU and memory at the right '
            'clock tick. It does not compute; it coordinates.',
        bodyAr:
            'وحدة التحكم تجلب كل تعليمة وتفك تشفيرها، ثم تفتح أو تغلق المسارات '
            'الصحيحة بين المسجلات ووحدة الحساب والمنطق والذاكرة في نبضة الساعة '
            'المناسبة. هي لا تحسب؛ هي تنسّق.',
      ),
      MachineSection(
        headingEn: "Registers: the CPU's pockets",
        headingAr: 'المسجلات: جيوب المعالج',
        bodyEn:
            'Registers are tiny, fastest storage inside the core: the program '
            'counter (PC) holds the next instruction address, the instruction '
            'register (IR) holds the current one, and general registers hold '
            'operands. Register access takes about one cycle; RAM takes hundreds.',
        bodyAr:
            'المسجلات تخزين صغير وأسرع ما يكون داخل النواة: عداد البرنامج (PC) يحمل '
            'عنوان التعليمة التالية، ومسجل التعليمة (IR) يحمل الحالية، والمسجلات '
            'العامة تحمل المعاملات. الوصول للمسجل يستغرق دورة واحدة تقريباً، '
            'بينما تستغرق RAM مئات الدورات.',
      ),
    ],
    terms: [
      MachineTerm(
        termEn: 'ALU',
        termAr: 'وحدة الحساب والمنطق',
        defEn: 'The circuit that computes and compares.',
        defAr: 'الدائرة التي تحسب وتقارن.',
      ),
      MachineTerm(
        termEn: 'Control unit',
        termAr: 'وحدة التحكم',
        defEn: 'Decodes instructions and steers data paths.',
        defAr: 'تفك تشفير التعليمات وتوجّه مسارات البيانات.',
      ),
      MachineTerm(
        termEn: 'Register',
        termAr: 'مسجل',
        defEn: 'A few bytes of ultra-fast storage inside the CPU.',
        defAr: 'بايتات قليلة من تخزين فائق السرعة داخل المعالج.',
      ),
      MachineTerm(
        termEn: 'Program counter',
        termAr: 'عداد البرنامج',
        defEn: 'Register holding the address of the next instruction.',
        defAr: 'مسجل يحمل عنوان التعليمة التالية.',
      ),
    ],
    quiz: [
      MachineQuiz(
        questionEn: 'Which part performs addition and comparisons?',
        questionAr: 'أي جزء ينفذ الجمع والمقارنات؟',
        optionsEn: ['The ALU', 'The control unit', 'RAM'],
        optionsAr: ['وحدة الحساب والمنطق', 'وحدة التحكم', 'RAM'],
        correctIndex: 0,
        explanationEn: 'Computing and comparing is exactly the ALU job.',
        explanationAr: 'الحساب والمقارنة هما وظيفة وحدة الحساب والمنطق بالضبط.',
      ),
      MachineQuiz(
        questionEn: 'The program counter (PC) holds...',
        questionAr: 'عداد البرنامج (PC) يحمل...',
        optionsEn: [
          'The address of the next instruction',
          'The last computed result',
          'The clock frequency',
        ],
        optionsAr: [
          'عنوان التعليمة التالية',
          'آخر نتيجة محسوبة',
          'تردد الساعة',
        ],
        correctIndex: 0,
        explanationEn: 'PC points forward so fetch knows where to read next.',
        explanationAr: 'يشير PC للأمام ليعرف الجلب من أين يقرأ تالياً.',
      ),
    ],
  ),
  MachineLesson(
    id: 'instruction_cycle',
    titleEn: 'Fetch–decode–execute',
    titleAr: 'جلب–فك–تنفيذ',
    summaryEn: 'The heartbeat of the CPU: every program is this loop, billions of times per second.',
    summaryAr:
        'نبض المعالج: كل برنامج هو هذه الحلقة، مليارات المرات في الثانية.',
    icon: Icons.loop_rounded,
    sections: [
      MachineSection(
        headingEn: 'The three steps',
        headingAr: 'الخطوات الثلاث',
        bodyEn:
            'Fetch: copy the instruction at address PC from memory into IR, then '
            'advance PC. Decode: the control unit reads the opcode and operands. '
            'Execute: the ALU, registers or memory perform the action. Then the '
            'loop repeats forever until halt.',
        bodyAr:
            'الجلب: انسخ التعليمة عند العنوان PC من الذاكرة إلى IR ثم قدّم PC. '
            'فك التشفير: تقرأ وحدة التحكم رمز العملية ومعاملاتها. التنفيذ: تنفذ '
            'وحدة الحساب والمنطق أو المسجلات أو الذاكرة الإجراء. ثم تتكرر الحلقة '
            'إلى ما لا نهاية حتى التوقف.',
      ),
      MachineSection(
        headingEn: 'A tiny program, step by step',
        headingAr: 'برنامج صغير خطوة بخطوة',
        bodyEn:
            'Three instructions, three simplified cycles. Notice address 100 is '
            'read and written as data while the instructions themselves also come '
            'from memory: one address space for both.',
        bodyAr:
            'ثلاث تعليمات، ثلاث دورات مبسطة. لاحظ أن العنوان 100 يُقرأ ويُكتب '
            'كبيانات، بينما التعليمات نفسها تأتي من الذاكرة أيضاً: فضاء عنونة '
            'واحد للاثنين.',
        code:
            'LOAD R1, [100]   ; R1 <- memory[100]\n'
            'ADD  R1, 1       ; R1 <- R1 + 1\n'
            'STORE [100], R1  ; memory[100] <- R1',
      ),
      MachineSection(
        headingEn: 'Clock, cycles and GHz',
        headingAr: 'الساعة والدورات والتردد',
        bodyEn:
            'A clock tick drives each micro-step; a 3 GHz clock ticks 3 billion '
            'times per second. Modern CPUs pipeline several instructions and run '
            'more than one per cycle, but fetch–decode–execute remains the '
            'foundation underneath.',
        bodyAr:
            'نبضة الساعة تقود كل خطوة دقيقة؛ ساعة 3 GHz تنبض 3 مليارات مرة في '
            'الثانية. المعالجات الحديثة تمرّر عدة تعليمات في خط أنابيب وتنفذ أكثر '
            'من واحدة في الدورة، لكن جلب–فك–تنفيذ يبقى الأساس تحت ذلك.',
      ),
    ],
    terms: [
      MachineTerm(
        termEn: 'Fetch',
        termAr: 'الجلب',
        defEn: 'Reading the next instruction from memory into IR.',
        defAr: 'قراءة التعليمة التالية من الذاكرة إلى IR.',
      ),
      MachineTerm(
        termEn: 'Decode',
        termAr: 'فك التشفير',
        defEn: 'Figuring out which operation and operands the bits mean.',
        defAr: 'معرفة العملية والمعاملات التي تعنيها البتات.',
      ),
      MachineTerm(
        termEn: 'Execute',
        termAr: 'التنفيذ',
        defEn: 'Performing the operation and writing results back.',
        defAr: 'إجراء العملية وكتابة النتائج обратно.',
      ),
      MachineTerm(
        termEn: 'Pipeline',
        termAr: 'خط الأنابيب',
        defEn: 'Overlapping stages of several instructions at once.',
        defAr: 'تراكب مراحل عدة تعليمات في الوقت نفسه.',
      ),
    ],
    quiz: [
      MachineQuiz(
        questionEn: 'During FETCH the CPU...',
        questionAr: 'أثناء الجلب يقوم المعالج بـ...',
        optionsEn: [
          'Copying the instruction at PC into IR',
          'Adding two numbers',
          'Writing to disk',
        ],
        optionsAr: [
          'نسخ التعليمة عند PC إلى IR',
          'جمع عددين',
          'الكتابة على القرص',
        ],
        correctIndex: 0,
        explanationEn: 'Fetch is a memory read into the instruction register.',
        explanationAr: 'الجلب قراءة من الذاكرة إلى مسجل التعليمة.',
      ),
      MachineQuiz(
        questionEn: 'After fetching, the PC usually...',
        questionAr: 'بعد الجلب، عادةً ما يكون PC...',
        optionsEn: [
          'Pointing to the next instruction',
          'Reset to zero',
          'Stopped',
        ],
        optionsAr: ['مشيراً إلى التعليمة التالية', 'مصفّراً', 'متوقفاً'],
        correctIndex: 0,
        explanationEn: 'Advancing PC keeps the loop moving forward.',
        explanationAr: 'تقديم PC يبقي الحلقة تتحرك للأمام.',
      ),
    ],
  ),
];

/// Deterministic maths question generator for Dart and Flutter.
///
/// Generates maths questions by topic and difficulty, each with the correct
/// answer, step-by-step worked solutions written for children and optional
/// multiple-choice distractors built from common mistakes. The same seed and
/// configuration always produce the same questions on every platform.
///
/// This is the only public entry point of the package. Everything under
/// `lib/src/` that is not exported here is private and may change at any time.
library;

export 'src/core/answer.dart'
    show
        Answer,
        ClockTimeAnswer,
        DecimalAnswer,
        DurationAnswer,
        FactorisedAnswer,
        FractionAnswer,
        IntegerAnswer,
        LinearExpressionAnswer,
        MoneyAnswer,
        QuadraticExpressionAnswer,
        QuotientRemainderAnswer,
        RatioAnswer,
        SolutionsAnswer;
export 'src/core/difficulty.dart' show Difficulty;
export 'src/core/generator_config.dart' show GeneratorConfig;
export 'src/core/question.dart' show Question;
export 'src/core/question_context.dart' show QuestionContext;
export 'src/core/question_generator.dart' show QuestionGenerator;
export 'src/core/seeded_random.dart' show SeededRandom, fnv1a32, mix32;
export 'src/core/solution_step.dart' show SolutionStep;
export 'src/core/topic.dart' show CustomTopic, Topic, TopicKey, isValidTopicId;
export 'src/engine/generator_registry.dart' show GeneratorRegistry;
export 'src/engine/maths_generator.dart' show MathsGenerator, builtInGenerators;
export 'src/engine/question_id.dart' show QuestionId;
export 'src/generators/addition_generator.dart' show AdditionGenerator;
export 'src/generators/angles_generator.dart' show AnglesGenerator;
export 'src/generators/area_and_perimeter_generator.dart'
    show AreaAndPerimeterGenerator;
export 'src/generators/circles_generator.dart' show CirclesGenerator;
export 'src/generators/decimals_generator.dart' show DecimalsGenerator;
export 'src/generators/division_generator.dart' show DivisionGenerator;
export 'src/generators/expanding_brackets_generator.dart'
    show ExpandingBracketsGenerator;
export 'src/generators/factorising_generator.dart' show FactorisingGenerator;
export 'src/generators/factors_and_primes_generator.dart'
    show FactorsAndPrimesGenerator;
export 'src/generators/fractions_generator.dart' show FractionsGenerator;
export 'src/generators/linear_equations_generator.dart'
    show LinearEquationsGenerator;
export 'src/generators/multiplication_generator.dart'
    show MultiplicationGenerator;
export 'src/generators/negative_numbers_generator.dart'
    show NegativeNumbersGenerator;
export 'src/generators/options.dart'
    show
        ArithmeticOptions,
        OperandRange,
        OperandRanges,
        RatioOptions,
        TimesTablesOptions,
        WordContext,
        WordItem,
        WordProblemsOptions;
export 'src/generators/order_of_operations_generator.dart'
    show OrderOfOperationsGenerator;
export 'src/generators/percentages_generator.dart' show PercentagesGenerator;
export 'src/generators/powers_and_roots_generator.dart'
    show PowersAndRootsGenerator;
export 'src/generators/quadratic_equations_generator.dart'
    show QuadraticEquationsGenerator;
export 'src/generators/ratio_generator.dart' show RatioGenerator;
export 'src/generators/sequences_generator.dart' show SequencesGenerator;
export 'src/generators/statistics_generator.dart' show StatisticsGenerator;
export 'src/generators/subtraction_generator.dart' show SubtractionGenerator;
export 'src/generators/times_tables_generator.dart' show TimesTablesGenerator;
export 'src/generators/word_problem_data.dart'
    show builtInItemKeys, builtInItemPrices, builtInWordNames;
export 'src/generators/word_problems_generator.dart' show WordProblemsGenerator;
export 'src/l10n/maths_strings.dart'
    show EnglishMathsStrings, ItemNoun, MathsStrings;
export 'src/utils/fraction.dart' show Fraction;
export 'src/version.dart' show packageVersion;

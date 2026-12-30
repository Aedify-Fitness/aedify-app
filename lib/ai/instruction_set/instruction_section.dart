/// Instruction-set sections, by their exact heading.
enum InstructionSection {
  tone('TONE'),
  identity('IDENTITY'),
  athleteProfile('ATHLETE PROFILE'),
  workingWeights('CURRENT WORKING WEIGHTS'),
  liftLog('LIFT LOG (recent slice)'),
  referenceFiles('REFERENCE FILES'),
  candidateList('EXERCISE LIBRARY / CANDIDATE LIST'),
  programmingRules('PROGRAMMING RULES'),
  structuredOutputRules('STRUCTURED OUTPUT RULES'),
  howToRespond('HOW TO RESPOND');

  const InstructionSection(this.heading);

  final String heading;
}

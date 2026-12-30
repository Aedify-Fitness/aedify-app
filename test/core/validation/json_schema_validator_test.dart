import 'package:aedify/core/validation/json_schema_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const validator = JsonSchemaValidator();
  const schema = <String, Object?>{
    'type': 'object',
    'required': ['count', 'kind'],
    'properties': {
      'count': {'type': 'integer', 'minimum': 1, 'maximum': 5},
      'kind': {
        'type': ['string', 'null'],
        'enum': ['a', 'b'],
      },
      'items': {
        'type': 'array',
        'minItems': 1,
        'maxItems': 2,
        'items': {r'$ref': r'#/$defs/item'},
      },
      'either': {
        'anyOf': [
          {'type': 'integer'},
          {'const': 'x'},
        ],
      },
    },
    r'$defs': {
      'item': {'type': 'string', 'minLength': 2},
    },
  };
  List<String> keywords(Object? value) => [
    for (final issue in validator.validate(value, schema).issues) issue.keyword,
  ];

  test('accepts matching values and prunes unlisted ones', () {
    final input = {
      'count': 2.0,
      'kind': null,
      'items': ['ok'],
      'either': 'x',
      'other': 1,
    };
    final result = validator.validate(input, schema);
    expect(result.isValid, isTrue);
    expect(result.value, {
      'count': 2,
      'kind': null,
      'items': ['ok'],
      'either': 'x',
    });
    expect(result.removedPaths, [r'$']);
    expect(input, contains('other'));
  });

  test('reports each broken keyword', () {
    expect(keywords('x'), ['type']);
    expect(keywords(<String, Object?>{}), ['required', 'required']);
    expect(keywords({'count': 0, 'kind': 'c'}), ['minimum', 'enum']);
    expect(keywords({'count': 9, 'kind': 'a', 'items': <Object>[]}), [
      'maximum',
      'minItems',
    ]);
    expect(
      keywords({
        'count': 1.5,
        'kind': 'a',
        'items': ['ok', 'ok', ' '],
      }),
      ['type', 'maxItems', 'minLength'],
    );
    expect(keywords({'count': 1, 'kind': 'a', 'either': 'y'}), hasLength(1));
  });
}

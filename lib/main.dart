import 'package:flutter/material.dart';

// ---------- Units as data (factor to base unit) ----------

const lengthUnits = <String, double>{
  'mm': 0.001,
  'cm': 0.01,
  'm': 1.0,
  'km': 1000.0,
  'mile': 1609.344,
};

const weightUnits = <String, double>{
  'g': 0.001,
  'kg': 1.0,
  'lb': 0.45359237,
};

const temperatureUnits = ['Celsius', 'Fahrenheit', 'Kelvin'];

// ---------- Pure conversion functions ----------

double convertByFactor(
    double value, String from, String to, Map<String, double> units) {
  return value * units[from]! / units[to]!;
}

double convertTemperature(double value, String from, String to) {
  // Celsius is the base unit.
  final celsius = switch (from) {
    'Fahrenheit' => (value - 32) * 5 / 9,
    'Kelvin' => value - 273.15,
    _ => value,
  };
  return switch (to) {
    'Fahrenheit' => celsius * 9 / 5 + 32,
    'Kelvin' => celsius + 273.15,
    _ => celsius,
  };
}

// ---------- One description per converter ----------

class Category {
  const Category(this.title, this.icon, this.color, this.units, this.convert);

  final String title;
  final IconData icon;
  final Color color;
  final List<String> units;
  final double Function(double value, String from, String to) convert;
}

final categories = <Category>[
  Category('Length', Icons.straighten, Colors.indigo,
      lengthUnits.keys.toList(),
      (v, f, t) => convertByFactor(v, f, t, lengthUnits)),
  Category('Weight', Icons.scale, Colors.teal, weightUnits.keys.toList(),
      (v, f, t) => convertByFactor(v, f, t, weightUnits)),
  const Category('Temperature', Icons.thermostat, Colors.deepOrange,
      temperatureUnits, convertTemperature),
];

// ---------- Checks ----------

void check(String name, double actual, double expected) {
  final passed = (actual - expected).abs() < 0.0001;
  debugPrint('${passed ? 'PASS' : 'FAIL'}: $name (got $actual)');
  assert(passed, name);
}

void runChecks() {
  check('1 km = 1000 m', convertByFactor(1, 'km', 'm', lengthUnits), 1000);
  check('1 mile = 1609.344 m',
      convertByFactor(1, 'mile', 'm', lengthUnits), 1609.344);
  check('1 kg = 1000 g', convertByFactor(1, 'kg', 'g', weightUnits), 1000);
  check('1 lb = 0.45359237 kg',
      convertByFactor(1, 'lb', 'kg', weightUnits), 0.45359237);
  check('100 C = 212 F',
      convertTemperature(100, 'Celsius', 'Fahrenheit'), 212);
  check('32 F = 0 C', convertTemperature(32, 'Fahrenheit', 'Celsius'), 0);
  check('0 C = 273.15 K',
      convertTemperature(0, 'Celsius', 'Kelvin'), 273.15);
}

// ---------- App ----------

void main() {
  runChecks();
  runApp(MaterialApp(
    title: 'Unit Converter',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorSchemeSeed: Colors.indigo,
      appBarTheme: const AppBarTheme(centerTitle: true),
    ),
    home: const HomePage(),
  ));
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Unit Converter')),
      body: PageBody(
        children: [
          Text('What do you want to convert?',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 20),
          for (final category in categories)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: CircleAvatar(
                  radius: 26,
                  backgroundColor: category.color,
                  child: Icon(category.icon, color: Colors.white),
                ),
                title: Text(category.title,
                    style: Theme.of(context).textTheme.titleLarge),
                subtitle: Text(category.units.join(', ')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ConverterPage(category: category),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------- Shared converter screen ----------

class ConverterPage extends StatefulWidget {
  const ConverterPage({super.key, required this.category});

  final Category category;

  @override
  State<ConverterPage> createState() => _ConverterPageState();
}

class _ConverterPageState extends State<ConverterPage> {
  final _controller = TextEditingController();
  late String _from = widget.category.units[0];
  late String _to = widget.category.units[1];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _result {
    final value = double.tryParse(_controller.text.trim());
    if (value == null || !value.isFinite) return '';
    final result = widget.category.convert(value, _from, _to);
    // Round only when displaying.
    return '${result.toStringAsFixed(4)} $_to';
  }

  String? get _error {
    final text = _controller.text.trim();
    if (text.isEmpty) return null;
    final value = double.tryParse(text);
    return value == null || !value.isFinite
        ? 'Enter a number, such as 12.5'
        : null;
  }

  Widget _dropdown(String label, String value, ValueChanged<String> onPick) {
    return InputDecorator(
      decoration: InputDecoration(
          labelText: label, border: const OutlineInputBorder()),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          isDense: true,
          items: [
            for (final unit in widget.category.units)
              DropdownMenuItem(value: unit, child: Text(unit)),
          ],
          onChanged: (unit) => setState(() => onPick(unit!)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final scheme = ColorScheme.fromSeed(seedColor: widget.category.color);
    return Theme(
      data: ThemeData(colorScheme: scheme),
      child: Scaffold(
      // The back arrow is added automatically.
      appBar: AppBar(
        title: Text(widget.category.title),
        centerTitle: true,
        backgroundColor: scheme.primaryContainer,
      ),
      body: PageBody(
        children: [
          TextField(
            controller: _controller,
            keyboardType: const TextInputType.numberWithOptions(
                decimal: true, signed: true),
            decoration: InputDecoration(
              labelText: 'Value',
              hintText: 'Type a number',
              errorText: _error,
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          _dropdown('From', _from, (u) => _from = u),
          IconButton(
            tooltip: 'Swap units',
            icon: const Icon(Icons.swap_vert),
            onPressed: () => setState(() {
              final old = _from;
              _from = _to;
              _to = old;
            }),
          ),
          _dropdown('To', _to, (u) => _to = u),
          const SizedBox(height: 24),
          Card(
            color: scheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Text('Result'),
                  const SizedBox(height: 8),
                  SelectableText(
                    result.isEmpty ? 'Enter a value above' : result,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: result.isEmpty ? 18 : 30,
                      fontWeight: FontWeight.bold,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            icon: const Icon(Icons.home),
            label: const Text('Back to home'),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      ),
    );
  }
}

// ---------- Shared page layout ----------

class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: children,
          ),
        ),
      ),
    );
  }
}

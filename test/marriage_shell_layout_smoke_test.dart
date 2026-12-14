import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  testWidgets("marriage list body fills shell without nested Scaffold", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(width: 80, child: ColoredBox(color: Colors.grey)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 56, child: ColoredBox(color: Colors.blue)),
                    Expanded(
                      child: ColoredBox(
                        color: const Color(0xFFF2F3F5),
                        child: SizedBox.expand(
                          child: Material(
                            color: const Color(0xFFF3F8F7),
                            child: SizedBox.expand(
                              child: LayoutBuilder(
                                builder: (context, c) {
                                  return Center(
                                    child: Text(
                                      "W=${c.maxWidth.toStringAsFixed(0)} H=${c.maxHeight.toStringAsFixed(0)}",
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    final text = tester.widget<Text>(find.textContaining("H=")).data!;
    // ignore: avoid_print
    print("RESULT: $text");
    expect(text.contains("H=0"), isFalse);
    final h = int.parse(text.split("H=").last);
    expect(h, greaterThan(100));
  });
}

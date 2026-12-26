var a = 1;

// missing ;
print(a)
a = 2;
print(a);

// extra )
print(a));
print(a);

// non-associative operator
a = 1 < 2 < 3;
print(a);

// while is not allowed yet
while a;
print(a);

// lexical error
var b = # 5;
print(b);

// if with no fi (must be last)
if a then
  print(a);

// declarations and every value type
var a;
var b = 5;
var c = 2.5;
var s = "hello";
var f = false;

// assignment and print
a = true;
print(a);

// every operator and precedence
a = 1 + 2 * 3;
a = a - b - c;
a = (a - b) * c;
a = a / b % 2;
a = a < b;
a = a <= b;
a = a > b;
a = a >= b;
a = a == b;
a = a != b;

// both forms of if, empty body, empty block
if a then fi
if a > 0 then print(a); else print(b); fi
{ }

// nesting
if a then
  if b then
    print(1);
  fi
fi
{
  {
    print(2);
  }
}

// upper-case keywords
IF a THEN PRINT(a); FI

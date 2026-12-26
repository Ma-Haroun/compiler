var x;
var y = 2.5;
var s = "a" + "b";
var t = true;
var f = false;
print(x);
print(y);
print(s);
print(t);
print(f);
print(7 / 2);
print(7 % 2);
print(-2 * 3);
print(1 + 2 * 3);
print(10 - 4 - 3);
print((1 + 2) * 3);
print(1 < 2);
print(2 <= 1);
print(3 > 2);
print(2 >= 3);
print(2 == 2);
print(2 != 2);
x = 5;
if x > 0 then print("positive"); fi
if x < 0 then print("negative"); else print("not negative"); fi
if false then fi
{ }
var i;
var j;
for i = 0; i < 0; i = i + 1 loop
  print("never");
pool
for i = 0; i < 2; i = i + 1 loop pool
for i = 1; i <= 3; i = i + 1 loop
  for j = 1; j <= 3; j = j + 1 loop
    print(i * j);
  pool
  if i == 2 then
    print("two");
  fi
pool

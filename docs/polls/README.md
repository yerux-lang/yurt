# The polls tutorial

The tutorial of Django, in Yurt, in seven parts. Each part has its own module in
[`examples/tutorial`](../../examples/tutorial), which keeps what the earlier ones wrote; the code shown
here is checked in CI against those files, and the tests of each part are run.

1. [A first view](part1.md)
2. [Models, migrations and the admin](part2.md)
3. [Views and templates](part3.md)
4. [Forms and voting](part4.md)
5. [Tests](part5.md)
6. [Static files](part6.md)
7. [Customizing the admin](part7.md)

```sh
cd examples/tutorial
yerux test src tests
yerux run src/main.yx
```

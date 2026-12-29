mnist: mnist.asm
	nasm -f bin mnist.asm -o mnist
	chmod +x mnist

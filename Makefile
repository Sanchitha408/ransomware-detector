all:
	gcc core/monitor.c -o core/monitor
	@echo "Compiled successfully!"

clean:
	rm -f core/monitor

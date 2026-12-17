import tkinter as tk
from tkinter import *

window = tk.Tk()
#label
label = Label(window, text='Hello world!',font=('Arial',40,'bold'), fg='green')
label.pack()
window.mainloop()
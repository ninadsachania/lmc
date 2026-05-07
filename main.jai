#import "String";
#load "imgui_sdl_gl.jai";
// #import "Debug";

WINDOW_TITLE :: "Little Man Computer";

SAMPLE_PROGRAMS :: string.[
    "Add two numbers",
    "Add three numbers",
    "Infinite Loop",
];

SAMPLE_PROGRAMS_CONTENTS :: string.[
    #string DONE
INP
STA 99
INP
ADD 99
OUT
HLT
DONE,
    #string DONE
INP
STA 99
INP
ADD 99
STA 99
INP
ADD 99
OUT
HLT
DONE,
    #string DONE
INPUT INP
OUT
BRA INPUT
DONE,
];

#assert(SAMPLE_PROGRAMS.count == SAMPLE_PROGRAMS_CONTENTS.count);

outputs: [..]string;
input: s16 = 0;

assembler_buffer: [8192]u8;


Lmc :: struct {
    MEMORY_SIZE :: 100;
    memory: [MEMORY_SIZE]u16;

    accumulator:          u16;
    program_counter:      u16;
    instruction_register: u16;
    address_register:     u16;
}

reset_registers :: (using chip: *Lmc) {
    accumulator          = 0x0;
    program_counter      = 0x0;
    instruction_register = 0x0;
    address_register     = 0x0;
}

reset_memory :: (using chip: *Lmc) {
    // @Refactor: There must be a better of doing this. MUST BE!
    for 0..memory.count-1 {
        memory[it] = 0x0;
    }
}

reset_all :: (chip: *Lmc) {
    reset_registers(chip);
    reset_memory(chip);

    array_reset(*outputs);
}

chip: Lmc;

assemble :: () {
    // Reminds me of my first year CS classes... Simpler times. Sigh!
    strlen :: (data: *u8) -> s64 {
        length := 0;

        while data.* != 0x0 {
            data += 1;
            length += 1;
        }

        return length;
    }

    length := strlen(*assembler_buffer[0]);

    // Maybe I should just copy the string???
    contents: string;
    assert(contents.data == null);
    assert(contents.count == 0);

    contents.data  = *assembler_buffer[0];
    contents.count = length;

    program: [..]u16;

    for split(contents, #char "\n") {
        line := trim(it);

        if line == "" then continue;

        if line == "INP" {
            array_add(*program, 901);
        } else if line == "OUT" {
            array_add(*program, 902);
        } else if line == "HLT" {
            array_add(*program, 0);
        } else if starts_with(line, "STA") {
            tokens := split(line, " ");
            address := to_integer(tokens[1]);
            array_add(*program, cast(u16) ((3 * 100) + address));
        } else if starts_with(line, "LDA") {
            tokens := split(line, " ");
            address := to_integer(tokens[1]);
            array_add(*program, cast(u16) ((5 * 100) + address));
        } else if starts_with(line, "ADD") {
            tokens := split(line, " ");
            address := to_integer(tokens[1]);
            array_add(*program, cast(u16) ((1 * 100) + address));
        } else if starts_with(line, "SUB") {
            tokens := split(line, " ");
            address := to_integer(tokens[1]);
            array_add(*program, cast(u16) ((2 * 100) + address));
        } else if starts_with(line, "BRP") {
            tokens := split(line, " ");
            address := to_integer(tokens[1]);
            array_add(*program, cast(u16) ((8 * 100) + address));
        } else if starts_with(line, "BRZ") {
            tokens := split(line, " ");
            address := to_integer(tokens[1]);
            array_add(*program, cast(u16) ((7 * 100) + address));
        } else if starts_with(line, "BRZ") {
            tokens := split(line, " ");
            address := to_integer(tokens[1]);
            array_add(*program, cast(u16) ((6 * 100) + address));
        } else {
            assert(false);
        }
    }

    // Load the program into memory.
    for program {
        chip.memory[it_index] = it;
    }

    free(program.data);
}

draw_menu_bar :: () {
    if ImGui.BeginMainMenuBar() {
        //
        // Reset.
        //
        if ImGui.BeginMenu("Reset") {
            // Reset registers.
            if ImGui.MenuItem("Reset Registers") {
                reset_registers(*chip);
            }

            // Reset memory.
            if ImGui.MenuItem("Reset Memory") {
                reset_memory(*chip);
            }

            ImGui.Separator();

            // Reset all.
            if ImGui.MenuItem("Reset All") {
                reset_all(*chip);
            }

            ImGui.EndMenu();
        }

        //
        // Sample Programs.
        //
        if ImGui.BeginMenu("Sample Programs") {

            for SAMPLE_PROGRAMS {
                if ImGui.MenuItem(it.data) {
                    //
                    // Clear the contents of assembler_buffer. This is **not** strictly
                    // need, but I'm doing it just to be on the safer side. @Speed!
                    //
                    // -njs, 5 May 2026
                    //
                    for 0..assembler_buffer.count-1 {
                        assembler_buffer[it] = 0;
                    }
                    
                    // Next, we copy the program.
                    for SAMPLE_PROGRAMS_CONTENTS[it_index] {
                        assembler_buffer[it_index] = it; 
                    }

                    // We don't have to worry about adding a NULL character at the end since
                    // we zeroed out the entire buffer above. Yay!
                }
            }

            ImGui.EndMenu();
        }

        ImGui.EndMainMenuBar();
    }
}

draw_registers :: () {
    register_label_color :: Vector4.{ 1.0, 1.0, 1.0, 1.0 };

    ImGui.Begin("Registers");

    //
    // Accumulator.
    //
    ImGui.TextColored(register_label_color, "Accumulator:");
    ImGui.SameLine();
    ImGui.Text("%", chip.accumulator);

    //
    // Program Counter.
    //
    ImGui.TextColored(register_label_color, "Program Counter:");
    ImGui.SameLine();
    ImGui.Text("%", chip.program_counter);

    //
    // Instruction Register.
    //
    ImGui.TextColored(register_label_color, "Instruction Register:");
    ImGui.SameLine();
    ImGui.Text("%", chip.instruction_register);

    //
    // Address Register.
    //
    ImGui.TextColored(register_label_color, "Address Register:");
    ImGui.SameLine();
    ImGui.Text("%", chip.address_register);

    ImGui.End();
}

draw_memory :: () {
    ImGui.Begin("Memory");

    if ImGui.BeginTable("Memory", 2) {
        ImGui.TableSetupColumn("Address");
        ImGui.TableSetupColumn("Value");
        ImGui.TableHeadersRow();

        for row: 0..chip.memory.count-1 {
            ImGui.TableNextRow();

            ImGui.TableSetColumnIndex(0);
            ImGui.Text("%", row);

            ImGui.TableSetColumnIndex(1);
            ImGui.Text("%", chip.memory[row]);
        }

        ImGui.EndTable();
    }

    ImGui.End();
}

draw_output :: () {
    color :: Vector4.{ 1.0, 1.0, 1.0, 1.0 };

    ImGui.Begin("Output");

    for outputs {
        ImGui.TextColored(color, it);
    }

    ImGui.End();
}

draw_input :: () {
    ImGui.Begin("Input");
    ImGui.InputScalar("Input", .S16, *input);

    if ImGui.Button("Enter") {
        // @TODO: Do something here!
        print("Input value: %\n", input);
    }
    ImGui.End();
}

draw_assembler :: () {
    ImGui.Begin("Assembler");
    ImGui.InputTextMultiline("Assembler", *assembler_buffer[0], assembler_buffer.count - 1, Vector2.{ -1, -1 });
    ImGui.End();
}

draw_controls :: () {
    ImGui.Begin("Controls");
    if ImGui.Button("Assemble") {
        reset_all(*chip);
        assemble();
    }

    if ImGui.Button("Execute") {
        print("@TODO: Implement Execute.\n");
    }
    ImGui.End();
}

draw_ui :: () {
    draw_menu_bar();

    draw_registers();
    draw_memory();
    draw_output();
    draw_input();
    draw_assembler();
    draw_controls();
}

main :: () {
    SDL_Init(SDL_INIT_VIDEO);

    window := SDL_CreateWindow(WINDOW_TITLE, SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED, 1280, 720, SDL_WINDOW_OPENGL|SDL_WINDOW_RESIZABLE);

    // Check that the window was successfully created
    if window == null {
        // In the case that the window could not be made...
        log_error("Could not create window: %", to_string(SDL_GetError()));
        exit(1);
    }

    log("%", to_string(ImGui.GetVersion()));

    // SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 3);
    // SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 3);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, xx SDL_GL_CONTEXT_PROFILE_CORE);

    gl_context := SDL_GL_CreateContext(window);
    if !gl_context {
        log_error("Could not create OpenGL context: %", to_string(SDL_GetError()));
        exit(1);
    }

    gl_load(*gl, SDL_GL_GetProcAddress);

    imgui_context := ImGui.CreateContext();

    // Setup ImGui binding
    ImGui_ImplSdl_Init(window);

    // Setup style
    ImGui.StyleColorsClassic();
    // ImGui.StyleColorsLight();

    io := ImGui.GetIO();

    clear_color := Vector4.{0.45, 0.55, 0.60, 1.00};

    f: float = 0.0;

    // Main loop
    done := false;
    while !done {
        // You can read the io.WantCaptureMouse, io.WantCaptureKeyboard flags to tell if dear imgui wants to use your inputs.
        // - When io.WantCaptureMouse is true, do not dispatch mouse input data to your main application.
        // - When io.WantCaptureKeyboard is true, do not dispatch keyboard input data to your main application.
        // Generally you may always pass all inputs to dear imgui, and hide them from your application based on those two flags.
        event: SDL_Event;
        while SDL_PollEvent(*event) {
            ImGui_ImplSdl_ProcessEvent(*event);
            if event.type == SDL_QUIT   done = true;
            if event.type == SDL_WINDOWEVENT && event.window.event == SDL_WINDOWEVENT_CLOSE && event.window.windowID == SDL_GetWindowID(window) {
                done = true;
            }
        }
        ImGui_ImplSdl_NewFrame(window);
        // Start the frame. This call will update the io.WantCaptureMouse, io.WantCaptureKeyboard flag that you can use to dispatch inputs (or not) to your application.
        ImGui.NewFrame();

        draw_ui();

        if ImGui.GetMouseCursor() == {
            case .Arrow;         SDL_SetCursor(cursor_arrow);
            case .TextInput;     SDL_SetCursor(cursor_text_input);
            case .Hand;          SDL_SetCursor(cursor_move);
            case .ResizeNS;      SDL_SetCursor(cursor_resize_ns);
            case .ResizeEW;      SDL_SetCursor(cursor_resize_ew);
            case .ResizeNESW;    SDL_SetCursor(cursor_resize_nesw);
            case .ResizeNWSE;    SDL_SetCursor(cursor_resize_nwse);
        }

        // Rendering
        ImGui.Render();
        glViewport(0, 0, xx io.DisplaySize.x, xx io.DisplaySize.y);
        glClearColor(clear_color.x, clear_color.y, clear_color.z, clear_color.w);
        glClear(GL_COLOR_BUFFER_BIT);
        ImGui_ImplSdl_RenderDrawLists(ImGui.GetDrawData());
        SDL_GL_SwapWindow(window);
    }

    // Cleanup
    ImGui_ImplSdl_Shutdown();
    ImGui.DestroyContext(imgui_context);
    SDL_GL_DeleteContext(gl_context);
    SDL_DestroyWindow(window);
    SDL_Quit();
}

#run {
    Compiler :: #import "Compiler";

    Compiler.set_build_options_dc(.{ output_executable_name = "lmc" });
}

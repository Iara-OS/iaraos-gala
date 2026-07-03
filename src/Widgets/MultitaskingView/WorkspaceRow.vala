/*
 * Copyright 2025 elementary, Inc. (https://elementary.io)
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Authored by: Leonhard Kargl <leo.kargl@proton.me>
 */

public class Gala.WorkspaceRow : Widget {
    public const int WORKSPACE_GAP = 24;

    public WindowManager wm { get; construct; }

    private NewWorkspaceButton new_workspace_button;

    public WorkspaceRow (WindowManager wm) {
        Object (wm: wm);
    }

    construct {
        new_workspace_button = new NewWorkspaceButton (wm);
        add_child (new_workspace_button);

        unowned var manager = wm.get_display ().get_workspace_manager ();
        manager.workspace_added.connect (add_workspace);
        manager.workspace_removed.connect (remove_workspace);
        manager.workspaces_reordered.connect (update_order);

        for (int i = 0; i < manager.n_workspaces; i++) {
            add_workspace (i);
        }
    }

    public override void allocate (Clutter.ActorBox allocation) {
        set_allocation (allocation);

        double progress = get_current_progress (SWITCH_WORKSPACE);
        int index = 0;
        for (var child = get_first_child (); child != null; child = child.get_next_sibling ()) {
            float preferred_width;
            child.get_preferred_width (-1, null, out preferred_width);

            var child_x = (float) Math.round ((progress + index) * (preferred_width + WORKSPACE_GAP));

            child.allocate_preferred_size (child_x, 0);

            index++;
        }
    }

    public override void update_progress (GestureAction action, double to) {
        if (action == SWITCH_WORKSPACE) {
            queue_relayout ();
        }
    }

    private void add_workspace (int index) {
        var workspace = wm.get_display ().get_workspace_manager ().get_workspace_by_index (index);
        insert_child_at_index (new WorkspaceClone (wm, workspace), index);
    }

    private void remove_workspace (int index) {
        remove_child (get_child_at_index (index));
    }

    private void update_order () {
        for (var child = get_first_child (); child != null; child = child.get_next_sibling ()) {
            if (!(child is WorkspaceClone)) {
                continue;
            }

            unowned var workspace_clone = (WorkspaceClone) child;
            set_child_at_index (workspace_clone, workspace_clone.workspace.index ());
        }
    }

    public override bool move_focus (FocusDirection direction) {
        var widget = (Widget) get_child_at_index ((int) (-get_current_commit (SWITCH_WORKSPACE)));
        return widget.focus (direction);
    }

    private class NewWorkspaceButton : CanvasActor {
        private const int WIDTH = 240;
        private const int HEIGHT = 120;
        private const int BORDER_RADIUS = 16;

        private WindowManager wm;

#if HAS_MUTTER49
        private Clutter.ClickGesture click_action;
#else
        private Clutter.ClickAction click_action;
#endif

        public NewWorkspaceButton (WindowManager wm) {
            this.wm = wm;
        }

        construct {
            reactive = true;

#if HAS_MUTTER49
            click_action = new Clutter.ClickGesture ();
            click_action.recognize.connect (activate_new_workspace);
#else
            click_action = new Clutter.ClickAction ();
            click_action.clicked.connect (activate_new_workspace);
#endif
            add_action (click_action);
        }

        public override void get_preferred_width (float for_height, out float min_width, out float natural_width) {
            min_width = natural_width = WIDTH;
        }

        public override void get_preferred_height (float for_width, out float min_height, out float natural_height) {
            min_height = natural_height = HEIGHT;
        }

        protected override void draw (Cairo.Context cr, int width, int height) {
            cr.set_operator (Cairo.Operator.CLEAR);
            cr.paint ();
            cr.set_operator (Cairo.Operator.OVER);

            Drawing.Utilities.cairo_rounded_rectangle (cr, 0.5, 0.5, width - 1, height - 1, BORDER_RADIUS);
            cr.set_source_rgba (1, 1, 1, 0.16);
            cr.fill_preserve ();
            cr.set_source_rgba (1, 1, 1, 0.46);
            cr.set_line_width (1);
            cr.stroke ();

            var center_x = width / 2.0;
            var plus_y = height / 2.0 - 18;
            cr.set_source_rgba (1, 1, 1, 0.88);
            cr.set_line_cap (Cairo.LineCap.ROUND);
            cr.set_line_width (4);
            cr.move_to (center_x - 13, plus_y);
            cr.line_to (center_x + 13, plus_y);
            cr.move_to (center_x, plus_y - 13);
            cr.line_to (center_x, plus_y + 13);
            cr.stroke ();

            cr.select_font_face ("Sans", Cairo.FontSlant.NORMAL, Cairo.FontWeight.BOLD);
            cr.set_font_size (14);
            Cairo.TextExtents extents;
            cr.text_extents (_("New Workspace"), out extents);
            cr.move_to (
                center_x - (extents.width / 2 + extents.x_bearing),
                height / 2.0 + 32
            );
            cr.show_text (_("New Workspace"));
        }

        private void activate_new_workspace () {
            unowned var display = wm.get_display ();
            unowned var manager = display.get_workspace_manager ();
            var last_index = manager.n_workspaces - 1;
            unowned var workspace = manager.get_workspace_by_index (last_index);

            if (workspace == null) {
                return;
            }

            if (Utils.get_n_windows (workspace) > 0) {
                manager.append_new_workspace (false, display.get_current_time ());
                workspace = manager.get_workspace_by_index (manager.n_workspaces - 1);
            }

            workspace.activate (display.get_current_time ());
        }
    }
}
